-- ===== 00_core.lua =====
-- Blox Fruits Menu - 00_core.lua
-- Namespace global BF : tous les fichiers sont concatenes par build.ps1.

BF = BF or {}

-- Re-execution propre : si le menu est deja charge, on le decharge avant de tout reconstruire.
if BF.Loaded then
    pcall(function()
        if BF.Unload then
            BF.Unload()
        end
    end)
    BF = {}
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local LocalPlayer = Players.LocalPlayer

BF.Version = "1.9.2"
BF.ConfigFile = "BloxFruitsMenu.json"
BF.Loaded = false

-- Palette « DarkNight » : nuit profonde bleu-violet, accent violet lunaire.
BF.Theme = {
    Bg = Color3.fromRGB(6, 7, 15),
    Bg2 = Color3.fromRGB(10, 12, 24),
    Sidebar = Color3.fromRGB(8, 10, 20),
    Panel = Color3.fromRGB(14, 17, 32),
    Card = Color3.fromRGB(17, 21, 39),
    Card2 = Color3.fromRGB(23, 28, 51),
    Border = Color3.fromRGB(42, 49, 82),
    BorderSoft = Color3.fromRGB(30, 36, 57),
    Accent = Color3.fromRGB(138, 124, 255),
    Accent2 = Color3.fromRGB(78, 123, 255),
    Accent3 = Color3.fromRGB(196, 167, 255),
    Text = Color3.fromRGB(233, 236, 255),
    Sub = Color3.fromRGB(160, 168, 200),
    Muted = Color3.fromRGB(107, 115, 150),
    Ok = Color3.fromRGB(94, 230, 168),
    Warn = Color3.fromRGB(245, 192, 107),
    Danger = Color3.fromRGB(255, 107, 129),
    Dark = Color3.fromRGB(5, 6, 16),
    TabActive = Color3.fromRGB(27, 33, 64),
    HeroA = Color3.fromRGB(58, 46, 112),
    HeroB = Color3.fromRGB(11, 13, 28),
    Track = Color3.fromRGB(26, 31, 54),
}

BF.Defaults = {
    ui = {
        toggleKey = "RightShift",
        panicKey = "End",
        scale = 100,
    },
    aimbot = {
        enabled = false,
        fov = 140,
        smooth = 0.35,
        part = "Head",
        targets = "Joueurs et PNJ",
        visibleOnly = false,
        key = "E",
        autoClick = false,
        cps = 8,
    },
    esp = {
        enabled = false,
        boxes = true,
        names = true,
        health = true,
        distance = true,
        tracers = false,
        maxDistance = 1500,
        objects = false,
        keywords = "Fruit, Chest",
    },
    movement = {
        speed = 16,
        jump = 50,
        fly = false,
        flySpeed = 60,
        noclip = false,
        infJump = false,
    },
    world = {
        fullbright = false,
        noFog = false,
    },
    teleport = {
        saved = {},
    },
    farm = {
        remotePath = "",
        args = "[]",
        interval = 1,
        running = false,
        mob = "Auto",
        autoMob = false,
        boss = "Auto",
        autoBoss = false,
        autoAttack = true,
        autoEquip = true,
        tpToTarget = true,
    },
    raid = {
        name = "Flame",
        running = false,
        autoBuy = false,
        pressButton = false,
        autoAwaken = false,
        autoLeave = false,
        radius = 3000,
        height = 30,
        autoAttack = true,
        autoEquip = true,
        tpToTarget = true,
    },
    collect = {
        chests = false,
        berries = false,
        fruits = false,
        attack = false,
        radius = 1000,
    },
}

BF.Flags = {}
BF.Connections = {}
BF.Cleanups = {}

function BF.Copy(v)
    if type(v) ~= "table" then
        return v
    end
    local t = {}
    for k, x in pairs(v) do
        t[k] = BF.Copy(x)
    end
    return t
end

function BF.Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" and type(dst[k]) == "table" then
            BF.Merge(dst[k], v)
        elseif type(v) ~= "table" then
            dst[k] = v
        end
    end
end

function BF.Trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function BF.IsFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function BF.Bind(signal, fn)
    local c = signal:Connect(fn)
    table.insert(BF.Connections, c)
    return c
end

function BF.OnCleanup(fn)
    table.insert(BF.Cleanups, fn)
end

function BF.Cleanup()
    for _, c in ipairs(BF.Connections) do
        pcall(function()
            c:Disconnect()
        end)
    end
    BF.Connections = {}
    for _, fn in ipairs(BF.Cleanups) do
        pcall(fn)
    end
    BF.Cleanups = {}
end

function BF.Log(msg)
    print("[BloxFruitsMenu] " .. tostring(msg))
end

function BF.Save()
    if type(writefile) ~= "function" then
        return
    end
    local ok, data = pcall(function()
        return HttpService:JSONEncode(BF.Flags)
    end)
    if ok then
        pcall(writefile, BF.ConfigFile, data)
    end
end

function BF.Load()
    BF.Flags = BF.Copy(BF.Defaults)
    if type(isfile) == "function" and type(readfile) == "function" and isfile(BF.ConfigFile) then
        local ok, data = pcall(readfile, BF.ConfigFile)
        if ok and data then
            local ok2, decoded = pcall(function()
                return HttpService:JSONDecode(data)
            end)
            if ok2 and type(decoded) == "table" then
                BF.Merge(BF.Flags, decoded)
            end
        end
    end

    -- Aucune fonction ne se reactive toute seule au chargement.
    BF.Flags.aimbot.enabled = false
    BF.Flags.aimbot.autoClick = false
    BF.Flags.esp.enabled = false
    BF.Flags.esp.objects = false
    BF.Flags.movement.fly = false
    BF.Flags.movement.noclip = false
    BF.Flags.movement.infJump = false
    BF.Flags.world.fullbright = false
    BF.Flags.world.noFog = false
    BF.Flags.farm.running = false
    BF.Flags.farm.autoMob = false
    BF.Flags.farm.autoBoss = false
    BF.Flags.raid.running = false
    BF.Flags.raid.autoBuy = false
    BF.Flags.raid.pressButton = false
    BF.Flags.raid.autoAwaken = false
    BF.Flags.raid.autoLeave = false
    BF.Flags.collect.chests = false
    BF.Flags.collect.berries = false
    BF.Flags.collect.fruits = false
    BF.Flags.collect.attack = false
end

function BF.Char()
    local c = LocalPlayer.Character
    if not c or not c.Parent then
        return nil
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health <= 0 then
        return nil
    end
    return c, h, r
end

function BF.Alive(plr)
    if not plr or not plr.Character then
        return false
    end
    local h = plr.Character:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
end

BF.Perf = { fps = 0 }

do
    local frames, acc = 0, 0
    BF.Bind(RunService.RenderStepped, function(dt)
        frames = frames + 1
        acc = acc + dt
        if acc >= 0.5 then
            BF.Perf.fps = frames / acc
            frames, acc = 0, 0
        end
    end)
end

function BF.Ping()
    local ok, v = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and v or 0
end

function BF.MemoryMb()
    local ok, v = pcall(function()
        return Stats.GetTotalMemoryUsageMb()
    end)
    return ok and v or 0
end

-- Horloge de session : heure serveur si disponible, sinon os.clock().
local function sessionClock()
    local ok, v = pcall(function()
        return workspace:GetServerTimeNow()
    end)
    if ok and type(v) == "number" then
        return v
    end
    return os.clock()
end

function BF.SessionElapsed()
    local t = sessionClock()
    if not BF.SessionStarted then
        BF.SessionStarted = t
    end
    return math.max(0, t - BF.SessionStarted)
end

function BF.CopyToClipboard(text)
    if type(setclipboard) == "function" then
        local ok = pcall(setclipboard, tostring(text))
        return ok
    end
    if type(toclipboard) == "function" then
        local ok = pcall(toclipboard, tostring(text))
        return ok
    end
    return false
end

function BF.ExecutorName()
    if type(identifyexecutor) == "function" then
        local ok, name = pcall(identifyexecutor)
        if ok and name then
            return tostring(name)
        end
    end
    if type(getexecutorname) == "function" then
        local ok, name = pcall(getexecutorname)
        if ok and name then
            return tostring(name)
        end
    end
    return "Inconnu"
end

local notifyGui, notifyHost

local function ensureNotify()
    if notifyGui and notifyGui.Parent then
        return
    end
    local parent
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and res then
            parent = res
        end
    end
    if not parent then
        parent = LocalPlayer:WaitForChild("PlayerGui")
    end

    notifyGui = Instance.new("ScreenGui")
    notifyGui.Name = "BFMenuNotify"
    notifyGui.ResetOnSpawn = false
    notifyGui.IgnoreGuiInset = true
    notifyGui.DisplayOrder = 1000
    notifyGui.Parent = parent

    notifyHost = Instance.new("Frame")
    notifyHost.BackgroundTransparency = 1
    notifyHost.AnchorPoint = Vector2.new(1, 1)
    notifyHost.Position = UDim2.new(1, -18, 1, -18)
    notifyHost.Size = UDim2.new(0, 330, 0, 0)
    notifyHost.AutomaticSize = Enum.AutomaticSize.Y
    notifyHost.Parent = notifyGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = notifyHost
end

local notifyTitles = { info = "INFO", ok = "OK", warn = "ATTENTION", error = "ERREUR" }

function BF.Notify(text, kind)
    ensureNotify()
    kind = kind or "info"
    local colors = {
        info = BF.Theme.Accent,
        ok = BF.Theme.Ok,
        warn = BF.Theme.Warn,
        error = BF.Theme.Danger,
    }
    local color = colors[kind] or BF.Theme.Accent

    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(1, 0, 0, 58)
    toast.Position = UDim2.new(0, 14, 0, 0)
    toast.BackgroundColor3 = BF.Theme.Card
    toast.BackgroundTransparency = 1
    toast.BorderSizePixel = 0
    toast.Parent = notifyHost

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = toast

    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 1
    stroke.Transparency = 0.55
    stroke.Parent = toast

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3, 1, -16)
    bar.Position = UDim2.new(0, 10, 0, 8)
    bar.BackgroundColor3 = color
    bar.BorderSizePixel = 0
    bar.Parent = toast

    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = bar

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 22, 0, 6)
    title.Size = UDim2.new(1, -34, 0, 12)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 9.5
    title.TextColor3 = color
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = notifyTitles[kind] or "INFO"
    title.Parent = toast

    local body = Instance.new("TextLabel")
    body.BackgroundTransparency = 1
    body.Position = UDim2.new(0, 22, 0, 20)
    body.Size = UDim2.new(1, -34, 0, 30)
    body.Font = Enum.Font.Gotham
    body.TextSize = 11
    body.TextColor3 = BF.Theme.Sub
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.TextWrapped = true
    body.Text = tostring(text)
    body.Parent = toast

    TweenService:Create(
        toast,
        TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { BackgroundTransparency = 0, Position = UDim2.new(0, 0, 0, 0) }
    ):Play()

    task.delay(4, function()
        if not toast.Parent then
            return
        end
        local fade = TweenService:Create(toast, TweenInfo.new(0.18), { BackgroundTransparency = 1 })
        fade:Play()
        fade.Completed:Connect(function()
            toast:Destroy()
        end)
    end)
end

function BF.Unload()
    if BF.Features and BF.Features.RestoreAll then
        pcall(BF.Features.RestoreAll)
    end
    BF.Cleanup()
    if BF.Gui then
        pcall(function()
            BF.Gui:Destroy()
        end)
        BF.Gui = nil
    end
    if notifyGui then
        pcall(function()
            notifyGui:Destroy()
        end)
        notifyGui = nil
    end
    if BF.UI then
        BF.UI.Window = nil
        BF.UI.Current = nil
    end
    BF.Loaded = false
    BF.Log("Menu decharge.")
end


-- ===== 10_ui_shell.lua =====
-- Blox Fruits Menu - 10_ui_shell.lua
-- Fenetre, barre de titre, sidebar, pages, pill de reouverture.

BF.UI = BF.UI or {}
local UI = BF.UI
local T = BF.Theme
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

UI.UserScale = 1

function UI.ResolveParent(parent)
    if type(parent) == "table" and parent.__isPage and parent.Frame then
        return parent.Frame
    end
    return parent
end

function UI.New(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        -- Une propriété refusée (version de Roblox, executor) ne doit jamais casser toute l'interface.
        local ok, err = pcall(function()
            inst[k] = v
        end)
        if not ok then
            BF.Log("UI.New " .. tostring(class) .. "." .. tostring(k) .. " : " .. tostring(err))
        end
    end
    if parent then
        inst.Parent = UI.ResolveParent(parent)
    end
    return inst
end

function UI.Corner(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = inst
    return c
end

function UI.Stroke(inst, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = inst
    return s
end

function UI.Label(parent, text, size, color, font, props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = tostring(text)
    l.TextSize = size or 12
    l.TextColor3 = color or T.Text
    l.Font = font or FONT
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    for k, v in pairs(props or {}) do
        local ok, err = pcall(function()
            l[k] = v
        end)
        if not ok then
            BF.Log("UI.Label." .. tostring(k) .. " : " .. tostring(err))
        end
    end
    l.Parent = UI.ResolveParent(parent)
    return l
end

local function makeWindowButton(parent, text, x, onClick)
    local b = UI.New("TextButton", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.new(1, x, 0, 24),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = T.Card2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Text = text,
        Font = FONT_BOLD,
        TextSize = 13,
        TextColor3 = T.Sub,
        AutoButtonColor = false,
    }, parent)
    UI.Corner(b, 15)
    UI.Stroke(b, T.Border, 1, 0.55)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.05, TextColor3 = T.Text }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.35, TextColor3 = T.Sub }):Play()
    end)
    b.MouseButton1Click:Connect(onClick)
    return b
end

-- Écran de démarrage animé, retiré à la première ouverture.
function UI.Splash()
    if UI._splash or not BF.Gui then
        return
    end
    local splash = UI.New("Frame", {
        Name = "Splash",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = T.Bg,
        BorderSizePixel = 0,
        ZIndex = 200,
    }, BF.Gui)

    local logo = UI.New("Frame", {
        Size = UDim2.fromOffset(96, 96),
        Position = UDim2.new(0.5, 0, 0.5, -66),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
        ZIndex = 201,
    }, splash)
    UI.Corner(logo, 26)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(T.Accent, T.Accent2)
    grad.Rotation = 45
    grad.Parent = logo
    UI.Label(logo, "☾", 46, T.Dark, FONT_BOLD, {
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 202,
    })

    UI.Label(splash, "DarkNight", 30, T.Text, FONT_BOLD, {
        Position = UDim2.new(0.5, 0, 0.5, 10),
        AnchorPoint = Vector2.new(0.5, 0),
        Size = UDim2.new(0, 320, 0, 36),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 201,
    })
    local lines = {
        "chargement de l'interface…",
        "un Night te regarde…",
        "la lune se lève…",
        "préparation des modules…",
    }
    UI.Label(splash, lines[(os.time() % #lines) + 1], 12, T.Sub, FONT, {
        Position = UDim2.new(0.5, 0, 0.5, 46),
        AnchorPoint = Vector2.new(0.5, 0),
        Size = UDim2.new(0, 320, 0, 18),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 201,
    })

    local track = UI.New("Frame", {
        Size = UDim2.fromOffset(220, 4),
        Position = UDim2.new(0.5, 0, 0.5, 76),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = T.Track,
        BorderSizePixel = 0,
        ZIndex = 201,
    }, splash)
    UI.Corner(track, 2)
    local fill = UI.New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
        ZIndex = 202,
    }, track)
    UI.Corner(fill, 2)
    TweenService:Create(fill, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(1, 0, 1, 0),
    }):Play()

    UI._splash = splash
end

function UI.HideSplash()
    local splash = UI._splash
    if not splash then
        return
    end
    UI._splash = nil
    for _, d in ipairs(splash:GetDescendants()) do
        if d:IsA("TextLabel") then
            TweenService:Create(d, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
        elseif d:IsA("Frame") then
            TweenService:Create(d, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
        end
    end
    local fade = TweenService:Create(splash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1,
    })
    fade:Play()
    fade.Completed:Connect(function()
        splash:Destroy()
    end)
end

function UI.CreateWindow()
    if UI.Window then
        return UI.Window
    end

    local parent
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and res then
            parent = res
        end
    end
    if not parent then
        parent = LocalPlayer:WaitForChild("PlayerGui")
    end

    local gui = UI.New("ScreenGui", {
        Name = "BloxFruitsMenu",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999,
    }, parent)
    BF.Gui = gui
    UI.Splash()

    local glow = UI.New("Frame", {
        Size = UDim2.fromOffset(1192, 802),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = T.Accent,
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, gui)
    UI.Corner(glow, 16)
    local glowScale = Instance.new("UIScale")
    glowScale.Parent = glow

    local root = UI.New("Frame", {
        Name = "Window",
        Size = UDim2.fromOffset(1180, 790),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = T.Bg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 2,
    }, gui)
    UI.Corner(root, 18)
    UI.Stroke(root, T.Border, 1, 0.15)

    local bg = Instance.new("UIGradient")
    bg.Color = ColorSequence.new(T.Bg2, T.Bg)
    bg.Rotation = 90
    bg.Parent = root

    local bar = UI.New("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, 78),
        BackgroundColor3 = T.Bg2,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, root)

    local barGradient = Instance.new("UIGradient")
    barGradient.Color = ColorSequence.new(T.Bg2, T.Bg)
    barGradient.Rotation = 0
    barGradient.Parent = bar

    local logo = UI.New("TextButton", {
        Name = "LogoButton",
        Size = UDim2.fromOffset(42, 42),
        Position = UDim2.fromOffset(22, 18),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
    }, bar)
    UI.Corner(logo, 12)
    UI.Stroke(logo, T.Accent, 1, 0.35)
    local logoGradient = Instance.new("UIGradient")
    logoGradient.Color = ColorSequence.new(T.Accent, T.Accent2)
    logoGradient.Rotation = 45
    logoGradient.Parent = logo
    UI.Label(logo, "☾", 22, T.Dark, FONT_BOLD, {
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    -- Œuf de Pâques : 7 clics sur le logo et la lune se réveille.
    BF.EasterEggs = BF.EasterEggs or {}
    local logoClicks = 0
    logo.MouseButton1Click:Connect(function()
        logoClicks = logoClicks + 1
        if logoClicks < 7 then
            return
        end
        logoClicks = 0
        BF.EasterEggs.logo = true
        local spin = TweenService:Create(
            logo,
            TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Rotation = 360 }
        )
        spin:Play()
        spin.Completed:Connect(function()
            logo.Rotation = 0
        end)
        BF.Notify("☾ Œuf de Pâques : la lune s'est réveillée. Bonne nuit.", "info")
    end)

    UI.Label(bar, "DarkNight", 18, T.Text, FONT_BOLD, {
        Position = UDim2.fromOffset(78, 17),
        Size = UDim2.new(0, 420, 0, 22),
        ZIndex = 4,
    })
    UI.Label(bar, "Menu complet · Luau · client-side · v" .. BF.Version, 10.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(78, 41),
        Size = UDim2.new(0, 520, 0, 16),
        ZIndex = 4,
    })

    local closeBtn = makeWindowButton(bar, "✕", -16, function()
        UI.Hide()
        BF.Notify("Menu masque. Raccourci : " .. tostring(BF.Flags.ui.toggleKey), "info")
    end)
    closeBtn.ZIndex = 5
    local minBtn = makeWindowButton(bar, "—", -54, function()
        UI.Hide()
    end)
    minBtn.ZIndex = 5

    local topLine = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 0, 78),
        BackgroundColor3 = T.Border,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, root)

    local sidebar = UI.New("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 222, 1, -116),
        Position = UDim2.fromOffset(0, 78),
        BackgroundColor3 = T.Sidebar,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, root)
    UI.New("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = T.BorderSoft,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, sidebar)

    -- Recherche d'onglet (filtre la liste de gauche).
    local search = UI.New("TextBox", {
        Name = "SearchTabs",
        Size = UDim2.new(1, -24, 0, 36),
        Position = UDim2.fromOffset(12, 14),
        BackgroundColor3 = T.Card,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Text = "",
        PlaceholderText = "Rechercher un onglet…",
        PlaceholderColor3 = T.Muted,
        TextColor3 = T.Text,
        Font = FONT,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ZIndex = 6,
    }, sidebar)
    UI.Corner(search, 10)
    UI.Stroke(search, T.BorderSoft, 1, 0.3)
    UI.New("UIPadding", {
        PaddingLeft = UDim.new(0, 28),
        PaddingRight = UDim.new(0, 10),
    }, search)
    UI.Label(sidebar, "⌕", 16, T.Muted, FONT_MED, {
        Position = UDim2.fromOffset(20, 14),
        Size = UDim2.fromOffset(18, 36),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 7,
    })

    local nav = UI.New("Frame", {
        Name = "Nav",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 4,
    }, sidebar)
    UI.New("UIPadding", {
        PaddingTop = UDim.new(0, 64),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 78),
    }, nav)
    UI.New("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, nav)

    -- Carte profil en bas de la barre latérale.
    local profile = UI.New("Frame", {
        Name = "SidebarProfile",
        Size = UDim2.new(1, -20, 0, 60),
        Position = UDim2.new(0, 10, 1, -70),
        BackgroundColor3 = T.Card,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, sidebar)
    UI.Corner(profile, 12)
    UI.Stroke(profile, T.Border, 1, 0.45)
    if UI.Avatar then
        UI.Avatar(profile, 38, {
            Position = UDim2.fromOffset(10, 11),
            Online = true,
            ZIndex = 7,
        })
    end
    local profileName = tostring(LocalPlayer.DisplayName or LocalPlayer.Name or "?")
    UI.Label(profile, profileName, 12, T.Text, FONT_BOLD, {
        Position = UDim2.fromOffset(58, 10),
        Size = UDim2.new(1, -66, 0, 18),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    UI.Label(profile, "@" .. tostring(LocalPlayer.Name or "?"), 10.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(58, 28),
        Size = UDim2.new(1, -66, 0, 16),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })

    local content = UI.New("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -222, 1, -116),
        Position = UDim2.fromOffset(222, 78),
        BackgroundTransparency = 1,
        ZIndex = 3,
    }, root)

    local header = UI.New("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 78),
        BackgroundTransparency = 1,
        ZIndex = 4,
    }, content)

    local title = UI.Label(header, "Tableau de bord", 22, T.Text, FONT_BOLD, {
        Position = UDim2.fromOffset(24, 14),
        Size = UDim2.new(1, -340, 0, 28),
        ZIndex = 4,
    })
    local subtitle = UI.Label(header, "", 11.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(24, 44),
        Size = UDim2.new(1, -340, 0, 18),
        ZIndex = 4,
    })

    local actions = UI.New("Frame", {
        Name = "Actions",
        Size = UDim2.new(0, 0, 0, 34),
        Position = UDim2.new(1, -24, 0, 22),
        AnchorPoint = Vector2.new(1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        ZIndex = 4,
    }, header)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, actions)

    local pageHost = UI.New("Frame", {
        Name = "Pages",
        Size = UDim2.new(1, 0, 1, -78),
        Position = UDim2.fromOffset(0, 78),
        BackgroundTransparency = 1,
        ZIndex = 3,
    }, content)

    local statusBar = UI.New("Frame", {
        Name = "StatusBar",
        Size = UDim2.new(1, 0, 0, 38),
        Position = UDim2.new(0, 0, 1, -38),
        BackgroundColor3 = T.Bg2,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, root)
    UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = T.BorderSoft,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, statusBar)

    local statusDot = UI.New("Frame", {
        Size = UDim2.fromOffset(8, 8),
        Position = UDim2.fromOffset(18, 15),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, statusBar)
    UI.Corner(statusDot, 4)
    local statusText = UI.Label(statusBar, "Prêt", 11, T.Sub, FONT, {
        Position = UDim2.fromOffset(32, 0),
        Size = UDim2.new(1, -220, 1, 0),
        ZIndex = 5,
    })
    UI.Label(statusBar, "v" .. BF.Version .. " · Luau", 10.5, T.Muted, FONT, {
        Position = UDim2.new(1, -16, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        Size = UDim2.fromOffset(190, 38),
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 5,
    })

    local scale = Instance.new("UIScale")
    scale.Parent = root

    local pill = UI.New("TextButton", {
        Size = UDim2.fromOffset(46, 34),
        Position = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "DN",
        Font = FONT_BOLD,
        TextSize = 13,
        TextColor3 = T.Dark,
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 3,
    }, gui)
    UI.Corner(pill, 8)
    UI.Stroke(pill, T.Accent, 1, 0.25)
    local pillGradient = Instance.new("UIGradient")
    pillGradient.Color = ColorSequence.new(T.Accent, T.Accent2)
    pillGradient.Rotation = 45
    pillGradient.Parent = pill

    UI.Window = {
        Gui = gui,
        Root = root,
        TitleBar = bar,
        Nav = nav,
        Content = content,
        PageHost = pageHost,
        ActionHost = actions,
        Title = title,
        Subtitle = subtitle,
        StatusText = statusText,
        StatusDot = statusDot,
        Scale = scale,
        Pill = pill,
        Search = search,
        Profile = profile,
        Tabs = {},
        Pages = {},
    }

    local function normalizeSearch(s)
        s = string.lower(tostring(s or ""))
        s = s:gsub("é", "e"):gsub("è", "e"):gsub("ê", "e"):gsub("ë", "e")
        s = s:gsub("à", "a"):gsub("â", "a"):gsub("ç", "c"):gsub("ô", "o"):gsub("î", "i"):gsub("û", "u")
        s = s:gsub("^%s+", ""):gsub("%s+$", "")
        return s
    end

    -- Filtre les onglets de la barre latérale d'après leur libellé.
    function UI.FilterTabs(query)
        local w = UI.Window
        if not w then
            return 0
        end
        local q = normalizeSearch(query)
        local shown = 0
        for _, tab in pairs(w.Tabs) do
            local hay = normalizeSearch(tab.LabelText or tab.Text.Text or "")
            local alt = normalizeSearch(tab.Id or "")
            local on = q == "" or string.find(hay, q, 1, true) ~= nil or string.find(alt, q, 1, true) ~= nil
            tab.Item.Visible = on
            if on then
                shown = shown + 1
            end
        end
        return shown
    end

    -- Badge numérique sur un onglet (0 ou nil = masqué).
    function UI.SetTabBadge(id, count)
        local w = UI.Window
        local tab = w and w.Tabs and w.Tabs[id]
        if not tab or not tab.Badge then
            return
        end
        if type(count) == "number" and count > 0 then
            tab.Badge.Text = tostring(count)
            tab.Badge.Visible = true
        else
            tab.Badge.Visible = false
        end
    end

    search:GetPropertyChangedSignal("Text"):Connect(function()
        UI.FilterTabs(search.Text)
        if normalizeSearch(search.Text) == "lune" then
            BF.EasterEggs.search = true
            BF.Notify("☾ Œuf de Pâques : la lune te regarde.", "info")
        end
    end)

    -- Œuf de Pâques : code Konami (↑ ↑ ↓ ↓ ← → ← → B A).
    local konami = { "Up", "Up", "Down", "Down", "Left", "Right", "Left", "Right", "B", "A" }
    local konamiIndex = 1
    BF.Bind(UIS.InputBegan, function(input)
        if not input or not input.KeyCode then
            return
        end
        local key = input.KeyCode.Name
        if key == konami[konamiIndex] then
            konamiIndex = konamiIndex + 1
            if konamiIndex > #konami then
                konamiIndex = 1
                BF.EasterEggs.konami = true
                BF.Notify("☾ Code Konami : la nuit t'appartient désormais.", "ok")
            end
        elseif key == konami[1] then
            konamiIndex = 2
        else
            konamiIndex = 1
        end
    end)

    local function updateScale()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
        local s = math.min(vp.X / 1240, vp.Y / 860)
        s = math.clamp(s, 0.6, 1) * (UI.UserScale or 1)
        scale.Scale = math.clamp(s, 0.5, 1.3)
        glowScale.Scale = scale.Scale
    end
    UI.UpdateScale = updateScale
    updateScale()

    if workspace.CurrentCamera then
        BF.Bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)
    end
    BF.Bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        updateScale()
    end)

    local dragging, dragStart, startPos = false, nil, nil
    bar.InputBegan:Connect(function(input)
        if
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging = true
            dragStart = input.Position
            startPos = root.Position
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then
            return
        end
        if
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            local delta = input.Position - dragStart
            root.Position =
                UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging = false
        end
    end)

    pill.MouseButton1Click:Connect(function()
        UI.ShowWindow()
    end)

    UI.ShowWindow()
    return UI.Window
end

function UI.Tab(id, text, glyph)
    local w = UI.Window
    local item = UI.New("TextButton", {
        Name = "Tab_" .. id,
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = T.TabActive,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
    }, w.Nav)
    UI.Corner(item, 10)

    local bar = UI.New("Frame", {
        Size = UDim2.new(0, 3, 0, 18),
        Position = UDim2.new(0, 0, 0.5, -9),
        BackgroundColor3 = T.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, item)
    UI.Corner(bar, 2)

    local icon = UI.Label(item, glyph, 15, T.Sub, FONT_MED, {
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(0, 20, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 6,
    })
    local label = UI.Label(item, text, 12.5, T.Sub, FONT_MED, {
        Position = UDim2.new(0, 42, 0, 0),
        Size = UDim2.new(1, -72, 1, 0),
        ZIndex = 6,
    })

    -- Badge (nombre de fonctionnalités actives pour l'Accueil).
    local badge = UI.Label(item, "0", 10, T.Dark, FONT_BOLD, {
        Size = UDim2.fromOffset(22, 18),
        Position = UDim2.new(1, -10, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = T.Accent,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        TextXAlignment = Enum.TextXAlignment.Center,
        Visible = false,
        ZIndex = 7,
    })
    UI.Corner(badge, 9)

    item.MouseEnter:Connect(function()
        if UI.Current ~= id then
            TweenService:Create(item, TweenInfo.new(0.12), { BackgroundTransparency = 0.55 }):Play()
        end
    end)
    item.MouseLeave:Connect(function()
        if UI.Current ~= id then
            TweenService:Create(item, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
        end
    end)
    item.MouseButton1Click:Connect(function()
        UI.Show(id)
    end)

    w.Tabs[id] = {
        Id = id,
        LabelText = text,
        Item = item,
        Bar = bar,
        Icon = icon,
        Text = label,
        Badge = badge,
    }
    return item
end

function UI.Page(id, title, subtitle, actions)
    local w = UI.Window
    local frame = UI.New("ScrollingFrame", {
        Name = "Page_" .. id,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = T.Border,
        ScrollBarImageTransparency = 0.2,
        Visible = false,
        ZIndex = 4,
    }, w.PageHost)
    UI.New("UIPadding", {
        PaddingLeft = UDim.new(0, 24),
        PaddingRight = UDim.new(0, 24),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 20),
    }, frame)
    UI.New("UIListLayout", {
        Padding = UDim.new(0, 12),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, frame)

    local page = {
        __isPage = true,
        Frame = frame,
        Title = title,
        Subtitle = subtitle,
        Actions = actions,
    }
    w.Pages[id] = page
    return page
end

function UI.Show(id)
    local w = UI.Window
    if not w or not w.Pages[id] then
        return
    end
    UI.HideSplash()
    if UI.ClosePopups then
        UI.ClosePopups()
    end
    -- Efface la recherche latérale pour toujours retrouver tous les onglets après navigation.
    if w.Search and type(w.Search.Text) == "string" and w.Search.Text ~= "" then
        w.Search.Text = ""
        UI.FilterTabs("")
    end
    UI.Current = id

    for pid, page in pairs(w.Pages) do
        page.Frame.Visible = (pid == id)
    end
    for tid, tab in pairs(w.Tabs) do
        local on = (tid == id)
        tab.Item.BackgroundTransparency = on and 0 or 1
        tab.Item.BackgroundColor3 = T.TabActive
        tab.Bar.BackgroundTransparency = on and 0 or 1
        tab.Icon.TextColor3 = on and T.Accent or T.Sub
        tab.Text.TextColor3 = on and T.Text or T.Sub
    end

    local page = w.Pages[id]
    w.Title.Text = page.Title
    w.Subtitle.Text = page.Subtitle

    -- Apparition de la page (léger zoom). Le UIScale est réutilisé à chaque affichage.
    local entry = page.EntryScale
    if not entry then
        entry = Instance.new("UIScale")
        entry.Parent = page.Frame
        page.EntryScale = entry
    end
    entry.Scale = 0.985
    TweenService:Create(entry, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Scale = 1,
    }):Play()

    for _, c in ipairs(w.ActionHost:GetChildren()) do
        if c:IsA("GuiObject") then
            c:Destroy()
        end
    end
    if page.Actions then
        pcall(page.Actions, w.ActionHost)
    end
    if page.OnShow then
        pcall(page.OnShow)
    end
    if w.Root.Visible == false then
        UI.ShowWindow()
    end
end

function UI.SetStatus(text, colorKey)
    local w = UI.Window
    if not w then
        return
    end
    w.StatusText.Text = tostring(text)
    local colors = {
        ok = T.Ok,
        warn = T.Warn,
        error = T.Danger,
        info = T.Accent,
    }
    w.StatusDot.BackgroundColor3 = colors[colorKey or "info"] or T.Accent
end

function UI.Hide()
    if UI.Window then
        UI.Window.Root.Visible = false
        UI.Window.Pill.Visible = true
    end
end

function UI.ShowWindow()
    if UI.Window then
        local root = UI.Window.Root
        root.Visible = true
        UI.Window.Pill.Visible = false
        -- Glissement d'ouverture (la position actuelle est conservée si la fenêtre a été déplacée).
        local px = root.Position
        local xs, xo = px.X.Scale, px.X.Offset
        local ys, yo = px.Y.Scale, px.Y.Offset
        root.Position = UDim2.new(xs, xo, ys, yo + 14)
        TweenService:Create(root, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(xs, xo, ys, yo),
        }):Play()
    end
end

function UI.ToggleWindow()
    if not UI.Window then
        return
    end
    if UI.Window.Root.Visible then
        UI.Hide()
    else
        UI.ShowWindow()
    end
end

function UI.ScaleValue()
    return UI.Window and UI.Window.Scale.Scale or 1
end

function UI.SetUserScale(percent)
    UI.UserScale = math.clamp((tonumber(percent) or 100) / 100, 0.7, 1.2)
    if UI.UpdateScale then
        UI.UpdateScale()
    end
end


-- ===== 11_ui_widgets.lua =====
-- Blox Fruits Menu - 11_ui_widgets.lua
-- Cartes, tuiles, boutons, toggles, badges, notes.

local UI = BF.UI
local T = BF.Theme
local TweenService = game:GetService("TweenService")
local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

function UI.Card(parent, title, subtitle, glyph, action)
    local card = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.Card,
        BorderSizePixel = 0,
    }, parent)
    UI.Corner(card, 14)
    UI.Stroke(card, T.Border, 1, 0.45)
    local cardGrad = Instance.new("UIGradient")
    cardGrad.Color = ColorSequence.new(T.Card2, T.Card)
    cardGrad.Rotation = 90
    cardGrad.Parent = card
    UI.New("UIPadding", {
        PaddingTop = UDim.new(0, 16),
        PaddingBottom = UDim.new(0, 16),
        PaddingLeft = UDim.new(0, 16),
        PaddingRight = UDim.new(0, 16),
    }, card)
    UI.New("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, card)

    local subLabel
    local actionW = action and (action.width or 104) or 0
    if title then
        local head = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, card)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 10),
        }, head)

        if glyph then
            local box = UI.New("Frame", {
                Size = UDim2.fromOffset(34, 34),
                BackgroundColor3 = T.Accent,
                BackgroundTransparency = 0.88,
                BorderSizePixel = 0,
            }, head)
            UI.Corner(box, 9)
            UI.Stroke(box, T.Accent, 1, 0.7)
            UI.Label(box, glyph, 15, T.Accent, FONT_BOLD, {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
            })
        end

        local reserve = (glyph and 44 or 0) + (action and (actionW + 10) or 0)
        local titles = UI.New("Frame", {
            Size = UDim2.new(1, -reserve, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, head)
        UI.New("UIListLayout", {
            Padding = UDim.new(0, 2),
        }, titles)

        UI.Label(titles, title, 14, T.Text, FONT_BOLD, {
            Size = UDim2.new(1, 0, 0, 18),
        })
        if subtitle then
            subLabel = UI.Label(titles, subtitle, 11, T.Sub, FONT, {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
            })
        end
        if action then
            UI.Button(head, action.text or "Gérer", action.kind or "primary", action.cb, actionW)
        end
    end

    local body = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, card)
    UI.New("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, body)
    return body, card, subLabel
end

function UI.Section(parent, text)
    return UI.Label(parent, text, 11, T.Accent, FONT_BOLD, {
        Size = UDim2.new(1, 0, 0, 18),
    })
end

function UI.Divider(parent)
    return UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = T.BorderSoft,
        BorderSizePixel = 0,
    }, parent)
end

function UI.Note(parent, text, glyph)
    local f = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.Card2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
    }, parent)
    UI.Corner(f, 8)
    UI.New("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, f)
    UI.Label(f, glyph or "•", 14, T.Accent, FONT_BOLD, {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(20, 20),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    UI.Label(f, text, 11.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(28, 0),
        Size = UDim2.new(1, -28, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    return f
end

function UI.Badge(parent, text, color)
    color = color or T.Accent
    local f = UI.New("Frame", {
        Size = UDim2.new(0, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = color,
        BackgroundTransparency = 0.87,
        BorderSizePixel = 0,
    }, parent)
    UI.Corner(f, 9)
    UI.New("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 2),
    }, f)
    UI.Label(f, text, 10, color, FONT_BOLD, {
        Size = UDim2.new(0, 0, 0, 14),
        AutomaticSize = Enum.AutomaticSize.X,
    })
    return f
end

function UI.KeyValue(parent, key, value, valueColor)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, key, 11.5, T.Sub, FONT, {
        Size = UDim2.new(0.45, 0, 1, 0),
    })
    local v = UI.Label(row, value, 11.5, valueColor or T.Text, FONT_MED, {
        Position = UDim2.new(0.45, 0, 0, 0),
        Size = UDim2.new(0.55, 0, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    return row, v
end

function UI.Row(parent, weights, gap)
    gap = gap or 12
    local sum = 0
    for _, w in ipairs(weights) do
        sum = sum + w
    end
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, parent)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, gap),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)

    local cols = {}
    for i, w in ipairs(weights) do
        local share = w / sum
        local col = UI.New("Frame", {
            Size = UDim2.new(share, -(gap * (#weights - 1)) * share, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, row)
        UI.New("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, col)
        cols[i] = col
    end
    return table.unpack(cols)
end

function UI.Sparkline(parent, color)
    local f = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
    }, parent)
    local layout = UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 2),
    }, f)
    local bars = {}
    for i = 1, 20 do
        local b = UI.New("Frame", {
            Size = UDim2.fromOffset(4, 2),
            BackgroundColor3 = color,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
        }, f)
        bars[i] = b
    end
    local values = {}
    for i = 1, 20 do
        values[i] = 0
    end

    local api = { Root = f }
    function api.Push(v)
        table.remove(values, 1)
        table.insert(values, math.clamp(tonumber(v) or 0, 0, 1))
        for i, b in ipairs(bars) do
            local h = math.max(2, 22 * values[i])
            b.Size = UDim2.fromOffset(4, h)
            b.BackgroundTransparency = 0.55 - values[i] * 0.35
        end
    end
    return api
end

function UI.Tile(parent, glyph, color)
    color = color or T.Accent
    local root = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 126),
        BackgroundColor3 = T.Card,
        BorderSizePixel = 0,
    }, parent)
    UI.Corner(root, 14)
    UI.Stroke(root, T.BorderSoft, 1, 0.25)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(T.Card2, T.Card)
    grad.Rotation = 90
    grad.Parent = root

    local iconBox = UI.New("Frame", {
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(12, 12),
        BackgroundColor3 = color,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
    }, root)
    UI.Corner(iconBox, 8)
    UI.Label(iconBox, glyph or "●", 14, color, FONT_BOLD, {
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    local label = UI.Label(root, "METRIQUE", 10.5, T.Sub, FONT_MED, {
        Position = UDim2.fromOffset(48, 12),
        Size = UDim2.new(1, -60, 0, 28),
    })
    local value = UI.Label(root, "—", 24, color, FONT_BOLD, {
        Position = UDim2.fromOffset(12, 46),
        Size = UDim2.new(1, -24, 0, 32),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local sub = UI.Label(root, "", 10, T.Sub, FONT, {
        Position = UDim2.fromOffset(12, 80),
        Size = UDim2.new(1, -24, 0, 14),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local track = UI.New("Frame", {
        Size = UDim2.new(0.36, -12, 0, 4),
        Position = UDim2.new(0, 12, 1, -14),
        BackgroundColor3 = T.Track,
        BorderSizePixel = 0,
    }, root)
    UI.Corner(track, 2)
    local fill = UI.New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
    }, track)
    UI.Corner(fill, 2)
    local spark = UI.Sparkline(root, color)
    spark.Root.Position = UDim2.new(0.5, 0, 1, -32)
    spark.Root.Size = UDim2.new(0.5, -12, 0, 20)

    local api = { Root = root }
    function api.Set(self, name, v, s, pct, sparkValue)
        if name then
            label.Text = string.upper(name)
        end
        value.Text = tostring(v)
        sub.Text = tostring(s or "")
        local p = math.clamp(tonumber(pct) or 0, 0, 1)
        fill.Size = UDim2.new(p, 0, 1, 0)
        if sparkValue then
            spark.Push(sparkValue)
        end
    end
    function api.Push(v)
        spark.Push(v)
    end
    return api
end

function UI.Tiles(parent, count, specs)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 126),
        BackgroundTransparency = 1,
    }, parent)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local tiles = {}
    for i = 1, count do
        local spec = specs and specs[i] or {}
        local t = UI.Tile(row, spec.glyph, spec.color)
        t.Root.Size = UDim2.new(1 / count, -(10 * (count - 1)) / count, 0, 126)
        tiles[i] = t
    end
    return table.unpack(tiles)
end

function UI.Button(parent, text, kind, cb, width)
    kind = kind or "ghost"
    local styles = {
        primary = { bg = Color3.new(1, 1, 1), text = T.Dark, stroke = T.Accent, gradient = { T.Accent, T.Accent2 } },
        ghost = { bg = T.Card2, text = T.Text, stroke = T.Border },
        danger = { bg = T.Danger, text = T.Danger, stroke = T.Danger, dim = 0.84 },
        success = { bg = T.Ok, text = T.Ok, stroke = T.Ok, dim = 0.84 },
    }
    local s = styles[kind] or styles.ghost
    local b = UI.New("TextButton", {
        Size = UDim2.fromOffset(width or 150, 34),
        BackgroundColor3 = s.bg,
        BackgroundTransparency = s.dim or 0,
        BorderSizePixel = 0,
        Text = text,
        Font = FONT_BOLD,
        TextSize = 12,
        TextColor3 = s.text,
        AutoButtonColor = false,
    }, parent)
    UI.Corner(b, 7)
    if s.gradient then
        local g = Instance.new("UIGradient")
        g.Color = ColorSequence.new(s.gradient[1], s.gradient[2])
        g.Rotation = 0
        g.Parent = b
    end
    if s.stroke then
        UI.Stroke(b, s.stroke, 1, kind == "primary" and 0.2 or 0.55)
    end
    local base = b.BackgroundTransparency
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = math.max(base, 0.12) }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = base }):Play()
    end)
    b.MouseButton1Click:Connect(function()
        if not cb then
            return
        end
        local ok, err = pcall(cb)
        if not ok then
            BF.Log("Bouton '" .. tostring(text) .. "' : " .. tostring(err))
            BF.Notify("Erreur : " .. tostring(err), "error")
        end
    end)
    return b
end

function UI.Toggle(parent, text, value, cb)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, text, 12, T.Text, FONT, {
        Size = UDim2.new(1, -52, 1, 0),
    })

    local state = value and true or false
    local pill = UI.New("Frame", {
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -38, 0.5, -10),
        BackgroundColor3 = state and T.Accent or T.BorderSoft,
        BorderSizePixel = 0,
    }, row)
    UI.Corner(pill, 10)
    local knob = UI.New("Frame", {
        Size = UDim2.fromOffset(14, 14),
        Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = state and T.Dark or T.Sub,
        BorderSizePixel = 0,
    }, pill)
    UI.Corner(knob, 7)

    local api = {}
    function api.Set(v, silent)
        state = v and true or false
        TweenService:Create(pill, TweenInfo.new(0.15), {
            BackgroundColor3 = state and T.Accent or T.BorderSoft,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = state and T.Dark or T.Sub,
        }):Play()
        if not silent and cb then
            local ok, err = pcall(cb, state)
            if not ok then
                BF.Notify("Erreur toggle : " .. tostring(err), "error")
            end
        end
    end
    function api.Get()
        return state
    end

    local hit = UI.New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)
    hit.MouseButton1Click:Connect(function()
        api.Set(not state)
    end)

    return api
end


-- ===== 12_ui_controls.lua =====
-- Blox Fruits Menu - 12_ui_controls.lua
-- Sliders, dropdowns, champs texte, keybinds, confirmation.

local UI = BF.UI
local T = BF.Theme
local UIS = game:GetService("UserInputService")
local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local function fmtNumber(v, step)
    if step and step < 1 then
        return string.format("%.2f", v)
    end
    return tostring(math.floor(v + 0.5))
end

function UI.Slider(parent, text, min, max, value, step, cb)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, text, 12, T.Text, FONT, {
        Size = UDim2.new(1, -80, 0, 20),
    })
    local valueLabel = UI.Label(row, "", 11.5, T.Accent, FONT_MED, {
        Position = UDim2.new(1, -80, 0, 0),
        Size = UDim2.fromOffset(80, 20),
        TextXAlignment = Enum.TextXAlignment.Right,
    })

    local track = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.fromOffset(0, 30),
        BackgroundColor3 = T.BorderSoft,
        BorderSizePixel = 0,
    }, row)
    UI.Corner(track, 3)
    local fill = UI.New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
    }, track)
    UI.Corner(fill, 3)
    local knob = UI.New("Frame", {
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = T.Text,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, track)
    UI.Corner(knob, 6)

    local hit = UI.New("TextButton", {
        Size = UDim2.new(1, 0, 0, 20),
        Position = UDim2.fromOffset(0, 22),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)

    local current = math.clamp(tonumber(value) or min, min, max)
    local api = {}

    local function apply(v, silent)
        v = math.clamp(tonumber(v) or min, min, max)
        if step and step > 0 then
            v = min + math.floor((v - min) / step + 0.5) * step
            v = math.clamp(v, min, max)
        end
        current = v
        local pct = (max > min) and ((v - min) / (max - min)) or 0
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, 0, 0.5, 0)
        valueLabel.Text = fmtNumber(v, step)
        if not silent and cb then
            local ok, err = pcall(cb, v)
            if not ok then
                BF.Notify("Erreur slider : " .. tostring(err), "error")
            end
        end
    end

    function api.Set(v, silent)
        apply(v, silent)
    end
    function api.Get()
        return current
    end

    local dragging = false
    local moveConn, endConn

    local function stopDrag()
        dragging = false
        if moveConn then
            moveConn:Disconnect()
            moveConn = nil
        end
        if endConn then
            endConn:Disconnect()
            endConn = nil
        end
    end

    hit.InputBegan:Connect(function(input)
        if
            input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch
        then
            return
        end
        dragging = true
        local function updateFromInput(i)
            local width = math.max(1, track.AbsoluteSize.X)
            local rel = (i.Position.X - track.AbsolutePosition.X) / width
            apply(min + math.clamp(rel, 0, 1) * (max - min))
        end
        updateFromInput(input)
        moveConn = UIS.InputChanged:Connect(function(i)
            if
                dragging
                and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch)
            then
                updateFromInput(i)
            end
        end)
        endConn = UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                stopDrag()
            end
        end)
    end)

    apply(current, true)
    return api
end

function UI.ClosePopups()
    if UI.ActivePopup then
        local close = UI.ActivePopup
        UI.ActivePopup = nil
        pcall(close)
    end
end

function UI.Dropdown(parent, text, options, value, cb)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, text, 12, T.Text, FONT, {
        Size = UDim2.new(1, -210, 1, 0),
    })

    local btn = UI.New("TextButton", {
        Size = UDim2.fromOffset(190, 30),
        Position = UDim2.new(1, -190, 0.5, -15),
        BackgroundColor3 = T.Card2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, row)
    UI.Corner(btn, 7)
    UI.Stroke(btn, T.Border, 1, 0.5)
    local btnText = UI.Label(btn, "", 11.5, T.Text, FONT_MED, {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -30, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    UI.Label(btn, "▾", 12, T.Accent, FONT_BOLD, {
        Position = UDim2.new(1, -22, 0, 0),
        Size = UDim2.fromOffset(14, 30),
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    local dd = {
        options = {},
        value = value,
    }

    local function refreshText()
        btnText.Text = tostring(dd.value or "—")
    end

    function dd.SetOptions(newOptions, keep)
        dd.options = {}
        for _, o in ipairs(newOptions or {}) do
            table.insert(dd.options, tostring(o))
        end
        if keep and dd.value then
            local found = false
            for _, o in ipairs(dd.options) do
                if o == dd.value then
                    found = true
                    break
                end
            end
            if not found then
                dd.value = dd.options[1]
            end
        else
            dd.value = dd.options[1]
        end
        refreshText()
        if UI.ActivePopup and dd.IsOpen then
            dd.Close()
            dd.Open()
        end
    end

    function dd.Set(v, silent)
        dd.value = tostring(v)
        refreshText()
        if not silent and cb then
            pcall(cb, dd.value)
        end
    end

    function dd.Get()
        return dd.value
    end

    function dd.Open()
        if #dd.options == 0 then
            BF.Notify("Aucune option disponible.", "info")
            return
        end
        UI.ClosePopups()
        local root = UI.Window.Root
        local scale = UI.ScaleValue()
        local overlay = UI.New("TextButton", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 60,
        }, root)
        local popup = UI.New("Frame", {
            BackgroundColor3 = T.Card,
            BorderSizePixel = 0,
            ZIndex = 61,
            ClipsDescendants = true,
        }, root)
        UI.Corner(popup, 8)
        UI.Stroke(popup, T.Border, 1, 0.3)

        local width = btn.AbsoluteSize.X / scale
        local height = math.min(#dd.options * 28 + 8, 240)
        local x = (btn.AbsolutePosition.X - root.AbsolutePosition.X) / scale
        local y = (btn.AbsolutePosition.Y - root.AbsolutePosition.Y) / scale + btn.AbsoluteSize.Y / scale + 4
        local maxX = root.AbsoluteSize.X / scale - width - 8
        local maxY = root.AbsoluteSize.Y / scale
        x = math.clamp(x, 8, math.max(8, maxX))
        if y + height > maxY - 8 then
            y = (btn.AbsolutePosition.Y - root.AbsolutePosition.Y) / scale - height - 4
        end
        y = math.max(8, y)
        popup.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
        popup.Size = UDim2.fromOffset(math.floor(width), height)

        local scroll = UI.New("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = T.Border,
            ZIndex = 62,
        }, popup)
        UI.New("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4),
        }, scroll)
        UI.New("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, scroll)

        for _, option in ipairs(dd.options) do
            local selected = option == dd.value
            local ob = UI.New("TextButton", {
                Size = UDim2.new(1, 0, 0, 27),
                BackgroundColor3 = selected and T.Accent or T.Card,
                BackgroundTransparency = selected and 0.85 or 1,
                BorderSizePixel = 0,
                Text = option,
                Font = selected and FONT_BOLD or FONT,
                TextSize = 11.5,
                TextColor3 = selected and T.Accent or T.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                ZIndex = 63,
            }, scroll)
            UI.New("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
            }, ob)
            ob.MouseEnter:Connect(function()
                if not selected then
                    ob.BackgroundTransparency = 0.9
                end
            end)
            ob.MouseLeave:Connect(function()
                if not selected then
                    ob.BackgroundTransparency = 1
                end
            end)
            ob.MouseButton1Click:Connect(function()
                dd.Set(option)
                dd.Close()
            end)
        end

        local function close()
            if overlay then
                overlay:Destroy()
                overlay = nil
            end
            if popup then
                popup:Destroy()
                popup = nil
            end
            dd.IsOpen = false
        end
        dd.Close = close
        dd.IsOpen = true
        overlay.MouseButton1Click:Connect(close)
        UI.ActivePopup = close
    end

    btn.MouseButton1Click:Connect(function()
        if dd.IsOpen then
            dd.Close()
        else
            dd.Open()
        end
    end)

    dd.SetOptions(options, false)
    if value then
        dd.value = tostring(value)
        refreshText()
    end
    return dd
end

function UI.TextBox(parent, text, placeholder, value, cb)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, text, 12, T.Text, FONT, {
        Size = UDim2.new(1, -210, 1, 0),
    })
    local box = UI.New("Frame", {
        Size = UDim2.fromOffset(190, 30),
        Position = UDim2.new(1, -190, 0.5, -15),
        BackgroundColor3 = T.Card2,
        BorderSizePixel = 0,
    }, row)
    UI.Corner(box, 7)
    local stroke = UI.Stroke(box, T.Border, 1, 0.5)

    local tb = UI.New("TextBox", {
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = tostring(value or ""),
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = T.Muted,
        Font = FONT,
        TextSize = 11.5,
        TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
    }, box)
    tb.Focused:Connect(function()
        stroke.Color = T.Accent
        stroke.Transparency = 0.2
    end)
    tb.FocusLost:Connect(function()
        stroke.Color = T.Border
        stroke.Transparency = 0.5
        if cb then
            pcall(cb, tb.Text)
        end
    end)

    local api = {}
    function api.Get()
        return tb.Text
    end
    function api.Set(v)
        tb.Text = tostring(v or "")
    end
    return api
end

function UI.Keybind(parent, text, value, cb)
    local row = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, parent)
    UI.Label(row, text, 12, T.Text, FONT, {
        Size = UDim2.new(1, -210, 1, 0),
    })
    local btn = UI.New("TextButton", {
        Size = UDim2.fromOffset(190, 30),
        Position = UDim2.new(1, -190, 0.5, -15),
        BackgroundColor3 = T.Card2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, row)
    UI.Corner(btn, 7)
    UI.Stroke(btn, T.Border, 1, 0.5)
    local label = UI.Label(btn, "", 11.5, T.Text, FONT_MED, {
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local key = tostring(value or "")
    local capturing = false
    local captureConn

    local api = {}
    local function refresh()
        label.Text = key ~= "" and key or "Aucune"
        label.TextColor3 = key ~= "" and T.Text or T.Muted
    end

    local function stopCapture()
        capturing = false
        if captureConn then
            captureConn:Disconnect()
            captureConn = nil
        end
        refresh()
    end

    function api.Set(v, silent)
        key = tostring(v or "")
        refresh()
        if not silent and cb then
            pcall(cb, key)
        end
    end
    function api.Get()
        return key
    end

    btn.MouseButton1Click:Connect(function()
        if capturing then
            stopCapture()
            return
        end
        capturing = true
        label.Text = "Appuie sur une touche…"
        label.TextColor3 = T.Accent
        captureConn = UIS.InputBegan:Connect(function(input)
            if not capturing then
                return
            end
            local captured = nil
            if input.UserInputType == Enum.UserInputType.Keyboard then
                captured = input.KeyCode.Name
                if captured == "Escape" then
                    captured = ""
                end
            elseif
                input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.MouseButton2
            then
                captured = input.UserInputType.Name
            end
            if captured then
                stopCapture()
                api.Set(captured)
            end
        end)
    end)

    btn.MouseButton2Click:Connect(function()
        stopCapture()
        api.Set("")
    end)

    refresh()
    return api
end

function UI.Confirm(title, message, onConfirm)
    local root = UI.Window.Root
    local overlay = UI.New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 70,
    }, root)

    local dialog = UI.New("Frame", {
        Size = UDim2.fromOffset(430, 200),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = T.Card,
        BorderSizePixel = 0,
        ZIndex = 71,
    }, root)
    UI.Corner(dialog, 12)
    UI.Stroke(dialog, T.Border, 1, 0.2)

    UI.Label(dialog, title, 16, T.Text, FONT_BOLD, {
        Position = UDim2.fromOffset(20, 18),
        Size = UDim2.new(1, -40, 0, 24),
        ZIndex = 72,
    })
    UI.Label(dialog, message, 11.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(20, 52),
        Size = UDim2.new(1, -40, 0, 80),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 72,
    })

    local function close()
        overlay:Destroy()
        dialog:Destroy()
    end

    local cancel = UI.Button(dialog, "Annuler", "ghost", close, 130)
    cancel.Position = UDim2.new(1, -300, 1, -56)
    cancel.ZIndex = 72

    local okBtn = UI.Button(dialog, "Confirmer", "danger", function()
        close()
        if onConfirm then
            local ok, err = pcall(onConfirm)
            if not ok then
                BF.Notify("Erreur confirmation : " .. tostring(err), "error")
            end
        end
    end, 130)
    okBtn.Position = UDim2.new(1, -150, 1, -56)
    okBtn.ZIndex = 72

    overlay.MouseButton1Click:Connect(close)
end


-- ===== 13_ui_home.lua =====
-- Blox Fruits Menu - 13_ui_home.lua
-- Accueil façon hub : avatar/profil, session, barres vie & énergie, fonctionnalités actives.
-- Toutes les valeurs viennent du client réel (aucune donnée inventée) ; repli propre si absent.

local UI = BF.UI
local T = BF.Theme
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

-- Horloge (heure serveur si disponible, sinon os.clock).
function UI.ClockNow()
    local ok, v = pcall(function()
        return workspace:GetServerTimeNow()
    end)
    if ok and type(v) == "number" then
        return v
    end
    return os.clock()
end

-- "MM:SS" (ou "H:MM:SS" au-delà d'une heure).
function UI.FormatClock(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, s)
    end
    return string.format("%02d:%02d", m, s)
end

local function readDataValue(data, childName)
    local child = data and data:FindFirstChild(childName)
    if not child then
        return nil
    end
    local ok, v = pcall(function()
        return child.Value
    end)
    if ok then
        return v
    end
    return nil
end

-- Données réelles du joueur local (Data.Level IntValue, Data.DevilFruit StringValue).
function UI.SelfProfile()
    local name = tostring(LocalPlayer.DisplayName or LocalPlayer.Name or "?")
    local handle = "@" .. tostring(LocalPlayer.Name or "?")
    local data = LocalPlayer:FindFirstChild("Data")
    local level = tonumber(readDataValue(data, "Level"))
    local fruit = readDataValue(data, "DevilFruit")
    if type(fruit) == "string" then
        fruit = string.match(fruit, "^%s*(.-)%s*$")
        if fruit == "" then
            fruit = nil
        end
    else
        fruit = nil
    end
    return name, handle, level, fruit
end

function UI.GreetingForHour(hour)
    hour = tonumber(hour) or 12
    if hour >= 5 and hour < 12 then
        return "Bonjour,"
    elseif hour >= 12 and hour < 18 then
        return "Bon après-midi,"
    elseif hour >= 18 and hour < 23 then
        return "Bonsoir,"
    end
    return "Bonne nuit,"
end

function UI.LocalGreeting()
    local hour = 12
    pcall(function()
        local d = os.date("*t")
        if type(d) == "table" and tonumber(d.hour) then
            hour = tonumber(d.hour)
        end
    end)
    return UI.GreetingForHour(hour)
end

function UI.SelfVitals()
    local char = LocalPlayer.Character
    local health, maxHealth
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            health = tonumber(hum.Health)
            maxHealth = tonumber(hum.MaxHealth)
        end
    end
    local energyObj = char and char:FindFirstChild("Energy")
    if not energyObj then
        energyObj = LocalPlayer:FindFirstChild("Energy")
    end
    local energy, maxEnergy
    if energyObj then
        local okV, ev = pcall(function()
            return energyObj.Value
        end)
        if okV then
            energy = tonumber(ev)
        end
        local okM, mv = pcall(function()
            return energyObj.MaxValue
        end)
        if okM then
            maxEnergy = tonumber(mv)
        end
        if not maxEnergy then
            local okA, av = pcall(function()
                return energyObj:GetAttribute("MaxValue")
            end)
            if okA then
                maxEnergy = tonumber(av)
            end
        end
    end
    return { health = health, maxHealth = maxHealth, energy = energy, maxEnergy = maxEnergy }
end

-- Avatar rond : photo réelle du joueur (GetUserThumbnailAsync) avec repli initiale.
function UI.Avatar(parent, px, opts)
    opts = opts or {}
    px = math.max(24, tonumber(px) or 40)
    local z = opts.ZIndex or 6
    local displayName = opts.Name
    if not displayName then
        displayName = LocalPlayer.DisplayName or LocalPlayer.Name or "?"
    end

    local frame = UI.New("Frame", {
        Name = opts.FrameName or "Avatar",
        Size = UDim2.fromOffset(px, px),
        Position = opts.Position or UDim2.fromOffset(0, 0),
        BackgroundColor3 = T.Card2,
        BorderSizePixel = 0,
        ZIndex = z,
    }, parent)
    UI.Corner(frame, math.floor(px / 2))
    UI.Stroke(frame, opts.Color or T.Accent, opts.StrokeThickness or 2, opts.StrokeTransparency or 0.3)

    local image = UI.New("ImageLabel", {
        Name = "AvatarImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = "",
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = z,
    }, frame)
    UI.Corner(image, math.floor(px / 2))

    local initialText = string.upper(string.sub(tostring(displayName), 1, 1))
    if initialText == "" then
        initialText = "?"
    end
    local initial = UI.Label(frame, initialText, math.floor(px * 0.38), T.Text, FONT_BOLD, {
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = z + 1,
    })

    if opts.Online then
        local dot = math.max(8, math.floor(px * 0.2))
        local ring = UI.New("Frame", {
            Name = "AvatarOnlineDot",
            Size = UDim2.fromOffset(dot, dot),
            Position = UDim2.new(1, -dot, 1, -dot),
            BackgroundColor3 = T.Ok,
            BorderSizePixel = 0,
            ZIndex = z + 3,
        }, frame)
        UI.Corner(ring, math.floor(dot / 2))
        UI.Stroke(ring, T.HeroB, 2, 0.1)
    end

    local userId = opts.UserId or LocalPlayer.UserId
    if userId ~= nil then
        task.spawn(function()
            local ok, content = pcall(function()
                return Players:GetUserThumbnailAsync(
                    userId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size150x150
                )
            end)
            if ok and type(content) == "string" and content ~= "" then
                local okSet = pcall(function()
                    image.Image = content
                end)
                if okSet then
                    initial.Visible = false
                end
            end
        end)
    end

    return { Frame = frame, Image = image, Initial = initial }
end

-- Barre libellé + valeur + jauge.
function UI.Bar(parent, labelText, y, color)
    color = color or T.Accent
    local label = UI.Label(parent, labelText, 10.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(0.5, 0, 0, 16),
        ZIndex = 8,
    })
    local value = UI.Label(parent, "—", 10.5, color, FONT_MED, {
        Position = UDim2.new(0.5, 0, 0, y),
        Size = UDim2.new(0.5, 0, 0, 16),
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 8,
    })
    local track = UI.New("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.fromOffset(0, y + 19),
        BackgroundColor3 = T.Track,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        ZIndex = 8,
    }, parent)
    UI.Corner(track, 3)
    local fill = UI.New("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        ZIndex = 9,
    }, track)
    UI.Corner(fill, 3)

    local api = { Label = label, Value = value, Track = track, Fill = fill }
    function api.Set(v, max, text)
        local pct = 0
        if type(v) == "number" and type(max) == "number" and max > 0 then
            pct = math.clamp(v / max, 0, 1)
        end
        fill.Size = UDim2.new(pct, 0, 1, 0)
        if text ~= nil then
            value.Text = tostring(text)
        elseif type(v) == "number" and type(max) == "number" then
            value.Text = tostring(math.floor(v + 0.5)) .. " / " .. tostring(math.floor(max + 0.5))
        elseif type(v) == "number" then
            value.Text = tostring(math.floor(v + 0.5))
        else
            value.Text = "—"
        end
    end
    return api
end

-- Carte héro : avatar, identité, niveau (Data.Level), session, vie et énergie.
function UI.HeroCard(parent)
    local hero = UI.New("Frame", {
        Name = "HomeHero",
        Size = UDim2.new(1, 0, 0, 158),
        BackgroundColor3 = T.HeroA,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, parent)
    UI.Corner(hero, 16)
    UI.Stroke(hero, T.Accent, 1, 0.55)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(T.HeroA, T.HeroB)
    grad.Rotation = 25
    grad.Parent = hero

    -- Halos décoratifs (style verre vert, purement visuels).
    local orb = UI.New("Frame", {
        Size = UDim2.fromOffset(240, 240),
        Position = UDim2.new(1, -130, 0, -110),
        BackgroundColor3 = T.Accent,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, hero)
    UI.Corner(orb, 120)
    local orb2 = UI.New("Frame", {
        Size = UDim2.fromOffset(120, 120),
        Position = UDim2.new(0.5, -90, 1, -70),
        BackgroundColor3 = T.Accent2,
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, hero)
    UI.Corner(orb2, 60)

    local displayName, handle = UI.SelfProfile()
    UI.Avatar(hero, 92, {
        Position = UDim2.fromOffset(22, 33),
        Online = true,
        Name = displayName,
        ZIndex = 6,
    })

    -- Salutation selon l'heure locale réelle (repli neutre si os.date indisponible).
    local greeting = UI.LocalGreeting()

    local ident = UI.New("Frame", {
        Name = "HomeIdentity",
        Size = UDim2.new(0.45, -150, 1, -44),
        Position = UDim2.fromOffset(134, 22),
        BackgroundTransparency = 1,
        ZIndex = 6,
    }, hero)
    local greetDot = UI.New("Frame", {
        Size = UDim2.fromOffset(6, 6),
        Position = UDim2.fromOffset(0, 5),
        BackgroundColor3 = T.Accent,
        BorderSizePixel = 0,
        ZIndex = 8,
    }, ident)
    UI.Corner(greetDot, 3)
    UI.Label(ident, greeting, 11.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -12, 0, 16),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    UI.Label(ident, displayName, 23, T.Text, FONT_BOLD, {
        Position = UDim2.fromOffset(0, 18),
        Size = UDim2.new(1, 0, 0, 30),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    UI.Label(ident, handle, 11.5, T.Sub, FONT, {
        Position = UDim2.fromOffset(0, 50),
        Size = UDim2.new(1, 0, 0, 16),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })

    -- Pastilles : niveau réel et fruit équipé (masquées si absents).
    local pills = UI.New("Frame", {
        Name = "HomePills",
        Position = UDim2.fromOffset(0, 76),
        Size = UDim2.new(0, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        ZIndex = 7,
    }, ident)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, pills)

    local pill = UI.New("Frame", {
        Name = "HomeLevelPill",
        Size = UDim2.new(0, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = T.Accent,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        Visible = false,
        LayoutOrder = 1,
        ZIndex = 7,
    }, pills)
    UI.Corner(pill, 12)
    UI.Stroke(pill, T.Accent, 1, 0.45)
    UI.New("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
    }, pill)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, pill)
    UI.Label(pill, "✦", 11, T.Accent, FONT_BOLD, {
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = 1,
        ZIndex = 8,
    })
    local pillLabel = UI.Label(pill, "Lv. —", 11, T.Accent, FONT_BOLD, {
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = 2,
        ZIndex = 8,
    })

    local fruitPill = UI.New("Frame", {
        Name = "HomeFruitPill",
        Size = UDim2.new(0, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = T.Accent3,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        ZIndex = 7,
    }, nil)
    UI.Corner(fruitPill, 12)
    UI.Stroke(fruitPill, T.Accent3, 1, 0.45)
    UI.New("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
    }, fruitPill)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, fruitPill)
    UI.Label(fruitPill, "◆", 10, T.Accent3, FONT_BOLD, {
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = 1,
        ZIndex = 8,
    })
    local fruitLabel = UI.Label(fruitPill, "", 11, T.Accent3, FONT_BOLD, {
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = 2,
        ZIndex = 8,
    })

    local stats = UI.New("Frame", {
        Name = "HomeVitals",
        Size = UDim2.new(0.47, -24, 1, -48),
        Position = UDim2.new(0.53, -8, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 6,
    }, hero)
    UI.Label(stats, "Cette session", 11, T.Sub, FONT, {
        Size = UDim2.new(0.5, 0, 0, 16),
        ZIndex = 8,
    })
    local sessVal = UI.Label(stats, "00:00", 22, T.Text, FONT_BOLD, {
        Name = "HomeSession",
        Size = UDim2.new(0.5, 0, 0, 28),
        Position = UDim2.new(0.5, 0, 0, -6),
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 8,
    })
    local health = UI.Bar(stats, "Vie", 34, T.Ok)
    health.Value.Name = "HomeHealthValue"
    health.Fill.Name = "HomeHealthFill"
    local energy = UI.Bar(stats, "Énergie", 78, T.Accent3)
    energy.Value.Name = "HomeEnergyValue"
    energy.Fill.Name = "HomeEnergyFill"

    local api = {
        Frame = hero,
        Pills = pills,
        Pill = pill,
        PillLabel = pillLabel,
        FruitPill = fruitPill,
        FruitLabel = fruitLabel,
        Session = sessVal,
        Health = health,
        Energy = energy,
    }
    function api.Refresh()
        sessVal.Text = UI.FormatClock(BF.SessionElapsed())
        local v = UI.SelfVitals()
        local hpText = "—"
        if type(v.health) == "number" then
            if type(v.maxHealth) == "number" and v.maxHealth > 0 then
                hpText = tostring(math.floor(v.health + 0.5)) .. " / " .. tostring(math.floor(v.maxHealth + 0.5))
            else
                hpText = tostring(math.floor(v.health + 0.5))
            end
        end
        health.Set(v.health, v.maxHealth, hpText)
        local enText = "—"
        if type(v.energy) == "number" then
            if type(v.maxEnergy) == "number" and v.maxEnergy > 0 then
                enText = tostring(math.floor(v.energy + 0.5)) .. " / " .. tostring(math.floor(v.maxEnergy + 0.5))
            else
                enText = tostring(math.floor(v.energy + 0.5))
            end
        end
        energy.Set(v.energy, v.maxEnergy, enText)
        local _, _, level, fruit = UI.SelfProfile()
        if type(level) == "number" then
            pillLabel.Text = "Lv. " .. tostring(math.floor(level + 0.5))
            pill.Visible = true
        else
            pillLabel.Text = "Lv. —"
            pill.Visible = false
        end
        if fruit then
            local shown = fruit
            if #shown > 26 then
                shown = string.sub(shown, 1, 25) .. "…"
            end
            fruitLabel.Text = shown
            fruitPill.Parent = pills
        else
            fruitLabel.Text = ""
            fruitPill.Parent = nil
        end
    end
    api.Refresh()
    return api
end

-- Fonctionnalités suivies sur l'Accueil (id, libellé, page cible, état réel).
UI.FEATURES = {
    {
        id = "aimbot",
        label = "Aimbot",
        page = "combat",
        active = function()
            return BF.Flags.aimbot.enabled == true
        end,
    },
    {
        id = "autoclick",
        label = "Auto-click",
        page = "combat",
        active = function()
            return BF.Flags.aimbot.autoClick == true
        end,
    },
    {
        id = "esp",
        label = "ESP joueurs",
        page = "visuals",
        active = function()
            return BF.Flags.esp.enabled == true
        end,
    },
    {
        id = "espobj",
        label = "ESP objets",
        page = "visuals",
        active = function()
            return BF.Flags.esp.objects == true
        end,
    },
    {
        id = "fly",
        label = "Vol",
        page = "movement",
        active = function()
            return BF.Flags.movement.fly == true
        end,
    },
    {
        id = "noclip",
        label = "Noclip",
        page = "movement",
        active = function()
            return BF.Flags.movement.noclip == true
        end,
    },
    {
        id = "infjump",
        label = "Saut infini",
        page = "movement",
        active = function()
            return BF.Flags.movement.infJump == true
        end,
    },
    {
        id = "farmmob",
        label = "Auto farm PNJ",
        page = "bloxfruits",
        active = function()
            return BF.Flags.farm.autoMob == true
        end,
    },
    {
        id = "farmboss",
        label = "Auto farm Boss",
        page = "bloxfruits",
        active = function()
            return BF.Flags.farm.autoBoss == true
        end,
    },
    {
        id = "remoteloop",
        label = "Boucle remote",
        page = "bloxfruits",
        active = function()
            local bf = BF.Features and BF.Features.BloxFruits
            return bf ~= nil and bf.running == true
        end,
    },
    {
        id = "raid",
        label = "Auto raid",
        page = "raid",
        active = function()
            return BF.Flags.raid.running == true
        end,
    },
}

-- Carte « Fonctionnalités actives » : puces avec chrono, clic = page du module, bouton Gérer.
function UI.ActiveFeaturesCard(parent)
    local function firstActivePage()
        for _, f in ipairs(UI.FEATURES) do
            local ok, on = pcall(f.active)
            if ok and on then
                return f.page
            end
        end
        return "combat"
    end

    local body, card, subLabel = UI.Card(parent, "Fonctionnalités actives", "Aucune fonctionnalité active", "✦", {
        text = "Gérer ›",
        width = 92,
        cb = function()
            UI.Show(firstActivePage())
        end,
    })
    if card then
        card.Name = "HomeFeaturesCard"
    end

    local wrap = UI.New("Frame", {
        Name = "FeatureChips",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, body)
    UI.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        Wraps = true,
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, wrap)

    local empty =
        UI.Label(wrap, "Aucune fonctionnalité active — active un module depuis les onglets.", 11.5, T.Muted, FONT, {
            Name = "FeaturesEmpty",
            Size = UDim2.new(1, 0, 0, 28),
        })

    local chips = {}
    local since = {}

    local function makeChip(f)
        local chip = UI.New("TextButton", {
            Name = "FeatureChip_" .. f.id,
            Size = UDim2.new(0, 0, 0, 30),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = T.Card2,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
        }, wrap)
        UI.Corner(chip, 15)
        UI.Stroke(chip, T.Border, 1, 0.3)
        UI.New("UIPadding", {
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 12),
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
        }, chip)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, chip)
        local dot = UI.New("Frame", {
            Size = UDim2.fromOffset(8, 8),
            BackgroundColor3 = T.Ok,
            BorderSizePixel = 0,
            LayoutOrder = 1,
        }, chip)
        UI.Corner(dot, 4)
        UI.Label(chip, f.label, 11.5, T.Text, FONT_MED, {
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = 2,
        })
        local timer = UI.Label(chip, "00:00", 10.5, T.Sub, FONT_MED, {
            Name = "FeatureTimer_" .. f.id,
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = 3,
        })
        chip.MouseButton1Click:Connect(function()
            UI.Show(f.page)
        end)
        return { chip = chip, timer = timer }
    end

    local api = { Card = card, Body = body, Chips = wrap }
    function api.Refresh()
        local now = UI.ClockNow()
        local seen = {}
        local count = 0
        for _, f in ipairs(UI.FEATURES) do
            local ok, on = pcall(f.active)
            if ok and on then
                count = count + 1
                seen[f.id] = true
                if since[f.id] == nil then
                    since[f.id] = now
                end
                local entry = chips[f.id]
                if not entry then
                    entry = makeChip(f)
                    chips[f.id] = entry
                end
                entry.timer.Text = UI.FormatClock(math.max(0, now - since[f.id]))
            end
        end
        for id, entry in pairs(chips) do
            if not seen[id] then
                entry.chip:Destroy()
                chips[id] = nil
                since[id] = nil
            end
        end
        if count == 0 then
            if empty.Parent == nil then
                empty.Parent = wrap
            end
            empty.Visible = true
            subLabel.Text = "Aucune fonctionnalité active · Clique sur Gérer pour ouvrir un module"
        else
            empty.Visible = false
            empty.Parent = nil
            if count == 1 then
                subLabel.Text = "1 fonctionnalité active · Clique pour gérer"
            else
                subLabel.Text = tostring(count) .. " fonctionnalités actives · Clique pour gérer"
            end
        end
        UI.SetTabBadge("dashboard", count)
    end
    return api
end


-- ===== 20_features_movement.lua =====
-- Blox Fruits Menu - 20_features_movement.lua
-- Registre des modules + vitesse, saut, vol, noclip, saut infini.

BF.Features = BF.Features or {}
BF.Features.Modules = BF.Features.Modules or {}

function BF.Features.Register(name, mod)
    BF.Features[name] = mod
    table.insert(BF.Features.Modules, mod)
end

function BF.Features.Init()
    for _, mod in ipairs(BF.Features.Modules) do
        if mod.Init then
            pcall(mod.Init)
        end
    end
end

function BF.Features.RestoreAll()
    for _, mod in ipairs(BF.Features.Modules) do
        if mod.Restore then
            pcall(mod.Restore)
        end
    end
end

local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local state = {
    humanoid = nil,
    baseSpeed = 16,
    baseJump = 50,
    baseUseJumpPower = false,
    modifiedSpeed = false,
    modifiedJump = false,
    bodyVelocity = nil,
    noclipTimer = 0,
    noclipped = {},
}

local function restoreNoclip()
    if next(state.noclipped) == nil then
        return
    end
    for part, original in pairs(state.noclipped) do
        if part and part.Parent then
            pcall(function()
                part.CanCollide = original
            end)
        end
    end
    state.noclipped = {}
end

local function stopFly(humanoid)
    if state.bodyVelocity then
        pcall(function()
            state.bodyVelocity:Destroy()
        end)
        state.bodyVelocity = nil
    end
    if humanoid and humanoid.Parent then
        pcall(function()
            humanoid.PlatformStand = false
        end)
    end
end

local function ensureFly(humanoid, root)
    if state.bodyVelocity and state.bodyVelocity.Parent then
        return
    end
    local bv = Instance.new("BodyVelocity")
    bv.Name = "BF_Fly"
    bv.MaxForce = Vector3.new(1000000, 1000000, 1000000)
    bv.Velocity = Vector3.new(0, 0, 0)
    bv.P = 1250
    bv.Parent = root
    state.bodyVelocity = bv
    pcall(function()
        humanoid.PlatformStand = true
    end)
end

local function updateFly(root, humanoid, dt)
    local flags = BF.Flags.movement
    if not flags.fly then
        stopFly(humanoid)
        return
    end
    ensureFly(humanoid, root)
    humanoid.PlatformStand = true
    local cam = workspace.CurrentCamera
    local dir = Vector3.new(0, 0, 0)
    if cam then
        if UIS:IsKeyDown(Enum.KeyCode.W) then
            dir = dir + cam.CFrame.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.S) then
            dir = dir - cam.CFrame.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.D) then
            dir = dir + cam.CFrame.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.A) then
            dir = dir - cam.CFrame.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then
            dir = dir + Vector3.new(0, 1, 0)
        end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
            dir = dir - Vector3.new(0, 1, 0)
        end
    end
    if dir.Magnitude > 0 then
        dir = dir.Unit * math.clamp(tonumber(flags.flySpeed) or 60, 10, 400)
    end
    if state.bodyVelocity then
        state.bodyVelocity.Velocity = dir
    end
end

local function updateNoclip(char, dt)
    if not BF.Flags.movement.noclip then
        restoreNoclip()
        return
    end
    state.noclipTimer = state.noclipTimer - dt
    if state.noclipTimer > 0 then
        return
    end
    state.noclipTimer = 0.2
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and state.noclipped[part] == nil then
            state.noclipped[part] = part.CanCollide
            part.CanCollide = false
        end
    end
end

local function restore()
    stopFly(state.humanoid)
    restoreNoclip()
    local hum = state.humanoid
    if hum and hum.Parent then
        if state.modifiedSpeed then
            pcall(function()
                hum.WalkSpeed = state.baseSpeed
            end)
        end
        if state.modifiedJump then
            pcall(function()
                hum.UseJumpPower = state.baseUseJumpPower
                hum.JumpPower = state.baseJump
            end)
        end
    end
    state.modifiedSpeed = false
    state.modifiedJump = false
end

local api = {}

function api.Init()
    BF.Bind(RunService.Heartbeat, function(dt)
        local ok, err = pcall(function()
            local char, humanoid, root = BF.Char()
            if not humanoid then
                stopFly(state.humanoid)
                return
            end
            if state.humanoid ~= humanoid then
                state.humanoid = humanoid
                state.baseSpeed = humanoid.WalkSpeed
                state.baseJump = humanoid.JumpPower
                state.baseUseJumpPower = humanoid.UseJumpPower
                state.modifiedSpeed = false
                state.modifiedJump = false
                restoreNoclip()
            end

            local flags = BF.Flags.movement
            local targetSpeed = math.clamp(tonumber(flags.speed) or 16, 16, 300)
            if targetSpeed ~= 16 then
                if math.abs(humanoid.WalkSpeed - targetSpeed) > 0.05 then
                    humanoid.WalkSpeed = targetSpeed
                end
                state.modifiedSpeed = true
            elseif state.modifiedSpeed then
                humanoid.WalkSpeed = state.baseSpeed
                state.modifiedSpeed = false
            end

            local targetJump = math.clamp(tonumber(flags.jump) or 50, 50, 400)
            if targetJump ~= 50 then
                humanoid.UseJumpPower = true
                if math.abs(humanoid.JumpPower - targetJump) > 0.05 then
                    humanoid.JumpPower = targetJump
                end
                state.modifiedJump = true
            elseif state.modifiedJump then
                humanoid.UseJumpPower = state.baseUseJumpPower
                humanoid.JumpPower = state.baseJump
                state.modifiedJump = false
            end

            updateFly(root, humanoid, dt)
            updateNoclip(char, dt)
        end)
        if not ok then
            BF.Log("Movement: " .. tostring(err))
        end
    end)

    BF.Bind(UIS.JumpRequest, function()
        if not BF.Flags.movement.infJump then
            return
        end
        local _, humanoid = BF.Char()
        if humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

api.Restore = restore

BF.Features.Register("Movement", api)


-- ===== 21_features_visuals.lua =====
-- Blox Fruits Menu - 21_features_visuals.lua
-- ESP joueurs et objets via Drawing API (aucune modification du jeu).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local HAS_DRAWING = type(Drawing) == "table" and type(Drawing.new) == "function"
local FONT_PLEX = 0
if HAS_DRAWING and Drawing.Fonts and Drawing.Fonts.Plex then
    FONT_PLEX = Drawing.Fonts.Plex
end

local playerDrawings = {}
local objectDrawings = {}
local objectCache = {}
local scanTimer = 0

local function newDrawing(class)
    if not HAS_DRAWING then
        return nil
    end
    local ok, obj = pcall(Drawing.new, class)
    if ok then
        return obj
    end
    return nil
end

local function removeDrawing(obj)
    if obj then
        pcall(function()
            obj:Remove()
        end)
    end
end

local function createPlayerDrawings()
    local d = {
        box = newDrawing("Square"),
        name = newDrawing("Text"),
        dist = newDrawing("Text"),
        health = newDrawing("Square"),
        tracer = newDrawing("Line"),
    }
    if d.box then
        d.box.Filled = false
        d.box.Thickness = 1
        d.box.Visible = false
    end
    if d.name then
        d.name.Size = 13
        d.name.Center = true
        d.name.Outline = true
        d.name.OutlineColor = Color3.new(0, 0, 0)
        d.name.Font = FONT_PLEX
        d.name.Visible = false
    end
    if d.dist then
        d.dist.Size = 11
        d.dist.Center = true
        d.dist.Outline = true
        d.dist.OutlineColor = Color3.new(0, 0, 0)
        d.dist.Font = FONT_PLEX
        d.dist.Visible = false
    end
    if d.health then
        d.health.Filled = true
        d.health.Thickness = 0
        d.health.Visible = false
    end
    if d.tracer then
        d.tracer.Thickness = 1
        d.tracer.Transparency = 0.45
        d.tracer.Visible = false
    end
    return d
end

local function getPlayerDrawings(plr)
    local d = playerDrawings[plr]
    if not d then
        d = createPlayerDrawings()
        playerDrawings[plr] = d
    end
    return d
end

local function hidePlayerDrawings(d)
    if not d then
        return
    end
    for _, obj in pairs(d) do
        if obj then
            obj.Visible = false
        end
    end
end

local function hideAllPlayers()
    for _, d in pairs(playerDrawings) do
        hidePlayerDrawings(d)
    end
end

local function destroyPlayerDrawings(plr)
    local d = playerDrawings[plr]
    if not d then
        return
    end
    for _, obj in pairs(d) do
        removeDrawing(obj)
    end
    playerDrawings[plr] = nil
end

local function clearObjectDrawings()
    for _, obj in pairs(objectDrawings) do
        removeDrawing(obj)
    end
    objectDrawings = {}
end

local function parseKeywords()
    local kws = {}
    local raw = tostring(BF.Flags.esp.keywords or "")
    for part in string.gmatch(raw .. ",", "([^,]+)") do
        local k = BF.Trim(part):lower()
        if k ~= "" then
            table.insert(kws, k)
        end
    end
    return kws
end

local function scanObjects()
    objectCache = {}
    if not BF.Flags.esp.objects then
        clearObjectDrawings()
        return
    end
    local kws = parseKeywords()
    if #kws == 0 then
        clearObjectDrawings()
        return
    end

    local queue = { { workspace, 0 } }
    local visited = 0
    local found = 0

    while #queue > 0 and visited < 4000 and found < 60 do
        local item = table.remove(queue, 1)
        local inst = item[1]
        local depth = item[2]
        visited = visited + 1

        local name = string.lower(inst.Name)
        local match = false
        for _, k in ipairs(kws) do
            if string.find(name, k, 1, true) then
                match = true
                break
            end
        end

        if match and inst ~= workspace then
            local part = nil
            if inst:IsA("BasePart") then
                part = inst
            elseif inst:IsA("Model") then
                part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
            end
            if part then
                local model = part:FindFirstAncestorOfClass("Model")
                local isCharacter = model and model:FindFirstChildOfClass("Humanoid")
                if not isCharacter then
                    table.insert(objectCache, { part = part, name = inst.Name })
                    found = found + 1
                end
            end
        end

        if depth < 5 then
            for _, child in ipairs(inst:GetChildren()) do
                if child ~= workspace.CurrentCamera and not child:IsA("Terrain") then
                    if not Players:GetPlayerFromCharacter(child) then
                        table.insert(queue, { child, depth + 1 })
                    end
                end
            end
        end
    end

    local alive = {}
    for _, entry in ipairs(objectCache) do
        alive[entry.part] = true
        if not objectDrawings[entry.part] then
            local txt = newDrawing("Text")
            if txt then
                txt.Size = 12
                txt.Center = true
                txt.Outline = true
                txt.OutlineColor = Color3.new(0, 0, 0)
                txt.Font = FONT_PLEX
                txt.Color = BF.Theme.Accent2
                txt.Visible = false
                objectDrawings[entry.part] = txt
            end
        end
    end

    for part, obj in pairs(objectDrawings) do
        if not alive[part] then
            removeDrawing(obj)
            objectDrawings[part] = nil
        end
    end
end

local function updateObjects(camera, vp)
    if not BF.Flags.esp.objects or not BF.Flags.esp.enabled then
        for _, obj in pairs(objectDrawings) do
            obj.Visible = false
        end
        return
    end
    local maxDist = tonumber(BF.Flags.esp.maxDistance) or 1500
    for _, entry in ipairs(objectCache) do
        local obj = objectDrawings[entry.part]
        if obj then
            local part = entry.part
            if part and part.Parent then
                local pos = part.Position + Vector3.new(0, 1.5, 0)
                local dist = (camera.CFrame.Position - part.Position).Magnitude
                local screen, onScreen = camera:WorldToViewportPoint(pos)
                if screen.Z > 0 and dist <= maxDist and onScreen then
                    obj.Position = Vector2.new(screen.X, screen.Y)
                    obj.Text = entry.name .. "  ·  " .. tostring(math.floor(dist)) .. " studs"
                    obj.Visible = true
                else
                    obj.Visible = false
                end
            else
                obj.Visible = false
            end
        end
    end
end

local function updatePlayers(camera, vp)
    local esp = BF.Flags.esp
    if not esp.enabled then
        hideAllPlayers()
        return
    end
    local maxDist = tonumber(esp.maxDistance) or 1500
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local d = getPlayerDrawings(plr)
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local head = char and char:FindFirstChild("Head")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and head and root then
                local dist = (camera.CFrame.Position - root.Position).Magnitude
                local top = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.6, 0))
                local bottom = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.8, 0))
                if dist <= maxDist and top.Z > 0 and bottom.Z > 0 then
                    local h = math.abs(bottom.Y - top.Y)
                    local w = h * 0.55
                    local x = top.X - w / 2
                    local y = top.Y
                    local hp = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
                    local color = BF.Theme.Ok
                    if hp < 0.3 then
                        color = BF.Theme.Danger
                    elseif hp < 0.6 then
                        color = BF.Theme.Warn
                    end

                    if d.box then
                        d.box.Visible = esp.boxes
                        d.box.Position = Vector2.new(x, y)
                        d.box.Size = Vector2.new(w, h)
                        d.box.Color = color
                    end
                    if d.name then
                        d.name.Visible = esp.names
                        d.name.Position = Vector2.new(x + w / 2, y - 16)
                        d.name.Text = plr.Name
                        d.name.Color = Color3.new(1, 1, 1)
                    end
                    if d.dist then
                        d.dist.Visible = esp.distance
                        d.dist.Position = Vector2.new(x + w / 2, y + h + 4)
                        d.dist.Text = tostring(math.floor(dist)) .. " studs"
                        d.dist.Color = BF.Theme.Sub
                    end
                    if d.health then
                        d.health.Visible = esp.health
                        d.health.Position = Vector2.new(x - 6, y + h * (1 - hp))
                        d.health.Size = Vector2.new(2, math.max(1, h * hp))
                        d.health.Color = color
                    end
                    if d.tracer then
                        d.tracer.Visible = esp.tracers
                        d.tracer.From = Vector2.new(vp.X / 2, vp.Y)
                        d.tracer.To = Vector2.new(x + w / 2, y + h)
                        d.tracer.Color = color
                    end
                else
                    hidePlayerDrawings(d)
                end
            else
                hidePlayerDrawings(d)
            end
        end
    end
end

local api = {}

function api.Init()
    if not HAS_DRAWING then
        BF.Notify("Drawing API indisponible : l'ESP ne peut pas s'afficher dans cet executor.", "warn")
        return
    end

    BF.Bind(Players.PlayerRemoving, function(plr)
        destroyPlayerDrawings(plr)
    end)

    BF.Bind(RunService.RenderStepped, function(dt)
        if not HAS_DRAWING then
            return
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end
        local vp = camera.ViewportSize
        scanTimer = scanTimer - dt
        if scanTimer <= 0 then
            scanTimer = 1
            pcall(scanObjects)
        end
        pcall(updatePlayers, camera, vp)
        pcall(updateObjects, camera, vp)
    end)
end

function api.Restore()
    hideAllPlayers()
    for plr in pairs(playerDrawings) do
        destroyPlayerDrawings(plr)
    end
    clearObjectDrawings()
    objectCache = {}
end

BF.Features.Register("Visuals", api)


-- ===== 22_features_combat.lua =====
-- Blox Fruits Menu - 22_features_combat.lua
-- Aimbot camera (client-side), cercle FOV, auto-click sur l'outil equipe.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local HAS_DRAWING = type(Drawing) == "table" and type(Drawing.new) == "function"

local fovCircle = nil
local npcCache = {}
local npcTimer = 0
local clickAcc = 0

local function ensureCircle()
    if not HAS_DRAWING or fovCircle then
        return
    end
    local ok, circle = pcall(Drawing.new, "Circle")
    if ok then
        fovCircle = circle
        fovCircle.Thickness = 1
        fovCircle.Filled = false
        fovCircle.Transparency = 0.55
        fovCircle.Color = BF.Theme.Accent
        fovCircle.Visible = false
    end
end

local function scanNpcs()
    npcCache = {}
    local queue = { { workspace, 0 } }
    local visited = 0
    while #queue > 0 and visited < 2500 and #npcCache < 120 do
        local item = table.remove(queue, 1)
        local inst = item[1]
        local depth = item[2]
        visited = visited + 1

        if inst:IsA("Model") and inst ~= LocalPlayer.Character then
            local hum = inst:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and not Players:GetPlayerFromCharacter(inst) then
                local part = inst:FindFirstChild("Head") or inst:FindFirstChild("HumanoidRootPart")
                if part then
                    table.insert(npcCache, { part = part, model = inst })
                end
            end
        end

        if depth < 4 then
            for _, child in ipairs(inst:GetChildren()) do
                if
                    child ~= workspace.CurrentCamera
                    and not child:IsA("Terrain")
                    and not Players:GetPlayerFromCharacter(child)
                then
                    table.insert(queue, { child, depth + 1 })
                end
            end
        end
    end
end

local function isVisible(camera, part, model, params)
    if not params then
        return true
    end
    local result = workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params)
    if not result then
        return true
    end
    return result.Instance:IsDescendantOf(model)
end

local function updateFov(flags)
    ensureCircle()
    if not fovCircle then
        return
    end
    local camera = workspace.CurrentCamera
    if not camera then
        fovCircle.Visible = false
        return
    end
    local vp = camera.ViewportSize
    fovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
    fovCircle.Radius = math.clamp(tonumber(flags.fov) or 140, 20, 600)
    fovCircle.Visible = flags.enabled == true
end

local function updateAimbot(dt)
    local flags = BF.Flags.aimbot
    updateFov(flags)
    if not flags.enabled then
        return
    end

    local key = tostring(flags.key or "")
    if key ~= "" and key ~= "Aucune" then
        local ok, keyCode = pcall(function()
            return Enum.KeyCode[key]
        end)
        if ok and keyCode and not UIS:IsKeyDown(keyCode) then
            return
        end
    end

    local camera = workspace.CurrentCamera
    if not camera then
        return
    end
    local vp = camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local maxFov = math.clamp(tonumber(flags.fov) or 140, 20, 600)
    local includePlayers = flags.targets ~= "PNJ"
    local includeNpcs = string.find(tostring(flags.targets), "PNJ") ~= nil

    local params = nil
    if flags.visibleOnly then
        params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LocalPlayer.Character }
    end

    local bestPart = nil
    local bestModel = nil
    local bestDistance = math.huge

    local function consider(part, model)
        if not part or not part.Parent then
            return
        end
        local screen, onScreen = camera:WorldToViewportPoint(part.Position)
        if screen.Z <= 0 or not onScreen then
            return
        end
        local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
        if dist <= maxFov and dist < bestDistance then
            if isVisible(camera, part, model, params) then
                bestPart = part
                bestModel = model
                bestDistance = dist
            end
        end
    end

    if includePlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local char = plr.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = char:FindFirstChild(flags.part)
                        or char:FindFirstChild("Head")
                        or char:FindFirstChild("HumanoidRootPart")
                    consider(part, char)
                end
            end
        end
    end

    if includeNpcs then
        for _, npc in ipairs(npcCache) do
            consider(npc.part, npc.model)
        end
    end

    if not bestPart then
        return
    end

    local desired = CFrame.lookAt(camera.CFrame.Position, bestPart.Position)
    local smooth = math.clamp(tonumber(flags.smooth) or 0.35, 0, 0.95)
    local alpha
    if smooth <= 0.02 then
        alpha = 1
    else
        local speed = (1 - smooth) * 30 + 3
        alpha = 1 - math.exp(-speed * dt)
    end
    camera.CFrame = camera.CFrame:Lerp(desired, alpha)
end

local function updateAutoClick(dt)
    local flags = BF.Flags.aimbot
    if not flags.autoClick then
        clickAcc = 0
        return
    end
    clickAcc = clickAcc + dt
    local cps = math.clamp(tonumber(flags.cps) or 8, 1, 20)
    if clickAcc >= 1 / cps then
        clickAcc = 0
        local char = LocalPlayer.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then
            pcall(function()
                tool:Activate()
            end)
        end
    end
end

local api = {}

function api.Init()
    BF.Bind(RunService.RenderStepped, function(dt)
        local flags = BF.Flags.aimbot
        npcTimer = npcTimer - dt
        if npcTimer <= 0 then
            npcTimer = 1
            if string.find(tostring(flags.targets), "PNJ") then
                pcall(scanNpcs)
            else
                npcCache = {}
            end
        end
        pcall(updateAimbot, dt)
        pcall(updateAutoClick, dt)
    end)
end

function api.Restore()
    if fovCircle then
        pcall(function()
            fovCircle:Remove()
        end)
        fovCircle = nil
    end
    npcCache = {}
    clickAcc = 0
end

BF.Features.Register("Combat", api)


-- ===== 23_features_world.lua =====
-- Blox Fruits Menu - 23_features_world.lua
-- Fullbright et suppression du brouillard (reversibles).

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local originals = nil
local timer = 0

local function capture()
    originals = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        GlobalShadows = Lighting.GlobalShadows,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
    }
end

local function restoreOriginals()
    if not originals then
        return
    end
    pcall(function()
        Lighting.Brightness = originals.Brightness
        Lighting.Ambient = originals.Ambient
        Lighting.OutdoorAmbient = originals.OutdoorAmbient
        Lighting.GlobalShadows = originals.GlobalShadows
        Lighting.FogStart = originals.FogStart
        Lighting.FogEnd = originals.FogEnd
    end)
    originals = nil
end

local function apply()
    local fb = BF.Flags.world.fullbright == true
    local nf = BF.Flags.world.noFog == true
    if not fb and not nf then
        restoreOriginals()
        return
    end
    if not originals then
        capture()
    end
    pcall(function()
        Lighting.Brightness = fb and 3 or originals.Brightness
        Lighting.Ambient = fb and Color3.new(1, 1, 1) or originals.Ambient
        Lighting.OutdoorAmbient = fb and Color3.new(1, 1, 1) or originals.OutdoorAmbient
        if fb then
            Lighting.GlobalShadows = false
        else
            Lighting.GlobalShadows = originals.GlobalShadows
        end
        Lighting.FogStart = nf and 1000000 or originals.FogStart
        Lighting.FogEnd = nf and 1000000 or originals.FogEnd
    end)
end

local api = {}

function api.Init()
    BF.Bind(RunService.Heartbeat, function(dt)
        timer = timer + dt
        if timer >= 0.25 then
            timer = 0
            apply()
        end
    end)
end

function api.Restore()
    restoreOriginals()
end

BF.Features.Register("World", api)


-- ===== 24_features_teleport.lua =====
-- Blox Fruits Menu - 24_features_teleport.lua
-- Téléportation client-side (joueurs, coordonnées, positions sauvegardées).
-- La position cible est réappliquée quelques instants via Heartbeat : certains serveurs
-- ramènent le personnage à sa position précédente après un déplacement instantané.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local api = {}

local HoldSeconds = 0.6
local holdConn = nil

local function cancelHold()
    if holdConn then
        holdConn:Disconnect()
        holdConn = nil
    end
end

BF.OnCleanup(cancelHold)

local function holdTarget(target)
    cancelHold()
    local elapsed = 0
    holdConn = RunService.Heartbeat:Connect(function(dt)
        elapsed = elapsed + (dt or 0)
        if elapsed >= HoldSeconds then
            cancelHold()
            return
        end
        local _, _, root = BF.Char()
        if not root then
            cancelHold()
            return
        end
        pcall(function()
            root.CFrame = target
        end)
    end)
end

local function applyTarget(target)
    local _, _, root = BF.Char()
    if not root then
        return false, "Personnage indisponible ou mort."
    end
    local ok, err = pcall(function()
        root.CFrame = target
    end)
    if not ok then
        return false, tostring(err)
    end
    holdTarget(target)
    return true
end

local function validCoords(x, y, z)
    if not (BF.IsFinite(x) and BF.IsFinite(y) and BF.IsFinite(z)) then
        return false
    end
    return math.abs(x) < 1000000 and math.abs(y) < 1000000 and math.abs(z) < 1000000
end

function api.Cancel()
    cancelHold()
end

function api.HoldSeconds()
    return HoldSeconds
end

function api.To(x, y, z)
    local _, _, root = BF.Char()
    if not root then
        return false, "Personnage indisponible ou mort."
    end
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not validCoords(x, y, z) then
        return false, "Coordonnees invalides."
    end
    -- Conserve la rotation actuelle du personnage.
    local rotation = root.CFrame - root.CFrame.Position
    local target = CFrame.new(Vector3.new(x, y, z)) * rotation
    local ok, err = applyTarget(target)
    if not ok then
        return false, err
    end
    return true, "Teleporte en " .. string.format("%.1f, %.1f, %.1f", x, y, z)
end

function api.ToPlayer(target)
    if not target then
        return false, "Aucun joueur selectionne."
    end
    if target == Players.LocalPlayer then
        return false, "Impossible de se teleporter sur soi-meme."
    end
    local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not targetRoot then
        return false, "Le joueur cible n'a pas de personnage actif."
    end
    local dest = targetRoot.CFrame * CFrame.new(0, 0, 3)
    local ok, err = applyTarget(dest)
    if not ok then
        return false, err
    end
    return true, "Teleporte vers " .. target.Name
end

function api.Save(name)
    local _, _, root = BF.Char()
    if not root then
        return false, "Personnage indisponible ou mort."
    end
    name = BF.Trim(name)
    local saved = BF.Flags.teleport.saved
    if name == "" then
        local n = 1
        while saved["Position " .. n] do
            n = n + 1
        end
        name = "Position " .. n
    end
    saved[name] = {
        x = root.Position.X,
        y = root.Position.Y,
        z = root.Position.Z,
    }
    BF.Save()
    return true, name
end

function api.Delete(name)
    local saved = BF.Flags.teleport.saved
    if not saved[name] then
        return false, "Position introuvable."
    end
    saved[name] = nil
    BF.Save()
    return true, name
end

function api.ToSaved(name)
    local p = BF.Flags.teleport.saved[name]
    if not p then
        return false, "Position introuvable."
    end
    return api.To(p.x, p.y, p.z)
end

function api.ToPart(part)
    if not part or not part:IsA("BasePart") then
        return false, "Destination introuvable."
    end
    local pos = part.Position + Vector3.new(0, 5, 0)
    return api.To(pos.X, pos.Y, pos.Z)
end

function api.List()
    local names = {}
    for name in pairs(BF.Flags.teleport.saved) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function api.Position()
    local _, _, root = BF.Char()
    if not root then
        return nil
    end
    return root.Position
end

function api.Restore()
    cancelHold()
end

BF.Features.Register("Teleport", api)


-- ===== 25_features_bloxfruits.lua =====
-- Blox Fruits Menu - 25_features_bloxfruits.lua
-- Outils specifiques Blox Fruits : exploration des remotes, testeur, boucle d'invocation.
-- Aucun nom d'action ni chemin de remote n'est invente : tout vient du build courant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local api = {
    running = false,
    status = "Arretee",
    lastError = "",
}

local function walk(startNode, segments)
    local node = startNode
    for _, seg in ipairs(segments) do
        if not node then
            return nil
        end
        node = node:FindFirstChild(seg)
    end
    return node
end

function api.ListRemotes()
    local list = {}
    local ok, descendants = pcall(function()
        return ReplicatedStorage:GetDescendants()
    end)
    if not ok then
        return list
    end
    for _, d in ipairs(descendants) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            table.insert(list, {
                name = d.Name,
                class = d.ClassName,
                path = d:GetFullName(),
                instance = d,
            })
            if #list >= 200 then
                break
            end
        end
    end
    table.sort(list, function(a, b)
        return a.path < b.path
    end)
    return list
end

function api.Resolve(path)
    path = BF.Trim(path)
    if path == "" then
        return nil, "Chemin vide."
    end
    local clean = path
    if string.sub(clean, 1, 5) == "game." then
        clean = string.sub(clean, 6)
    end
    local segments = {}
    for seg in string.gmatch(clean, "[^%.]+") do
        table.insert(segments, seg)
    end
    if #segments == 0 then
        return nil, "Chemin invalide."
    end

    local node = walk(game, segments)
    if not node then
        node = walk(ReplicatedStorage, segments)
    end
    if not node and #segments == 1 then
        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
            if d.Name == segments[1] and (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) then
                node = d
                break
            end
        end
    end
    if node and (node:IsA("RemoteEvent") or node:IsA("RemoteFunction")) then
        return node
    end
    return nil, "Remote introuvable : " .. path
end

function api.ParseArgs(text)
    text = BF.Trim(text)
    if text == "" then
        return {}
    end
    local okJson, decoded = pcall(function()
        return HttpService:JSONDecode(text)
    end)
    if okJson then
        if type(decoded) == "table" then
            if #decoded > 0 or next(decoded) == nil then
                return decoded
            end
            return { decoded }
        end
        return { decoded }
    end

    local args = {}
    for part in string.gmatch(text .. ",", "([^,]*),") do
        local p = BF.Trim(part)
        if p ~= "" then
            local lower = string.lower(p)
            local v
            if lower == "true" then
                v = true
            elseif lower == "false" then
                v = false
            else
                local n = tonumber(p)
                if n then
                    v = n
                else
                    local quoted = string.match(p, '^"(.*)"$') or string.match(p, "^'(.*)'$")
                    v = quoted or p
                end
            end
            table.insert(args, v)
        end
    end
    return args
end

function api.Call(remote, args, mode)
    if not remote then
        return false, "Remote nil."
    end
    mode = mode or (remote:IsA("RemoteFunction") and "invoke" or "fire")
    if mode == "invoke" then
        if not remote:IsA("RemoteFunction") then
            return false, "Ce remote n'est pas une RemoteFunction."
        end
        local ok, res = pcall(function()
            return remote:InvokeServer(table.unpack(args))
        end)
        if ok then
            return true, res
        end
        return false, res
    end
    if not remote:IsA("RemoteEvent") then
        return false, "Ce remote n'est pas une RemoteEvent."
    end
    local ok, res = pcall(function()
        remote:FireServer(table.unpack(args))
    end)
    if ok then
        return true, "Envoye"
    end
    return false, res
end

function api.Test(path, argsText, mode)
    local remote, err = api.Resolve(path)
    if not remote then
        return false, err
    end
    local args = api.ParseArgs(argsText)
    local ok, res = api.Call(remote, args, mode)
    if ok then
        return true, "OK : " .. tostring(res)
    end
    return false, tostring(res)
end

function api.Start()
    if api.running then
        return true
    end
    local remote, err = api.Resolve(BF.Flags.farm.remotePath)
    if not remote then
        return false, tostring(err)
    end
    local args = api.ParseArgs(BF.Flags.farm.args)
    api.running = true
    BF.Flags.farm.running = true
    api.status = "En cours (" .. remote.Name .. ")"
    api.lastError = ""
    BF.Save()

    task.spawn(function()
        local fails = 0
        while api.running and BF.Flags.farm.running do
            local r = api.Resolve(BF.Flags.farm.remotePath)
            if not r then
                api.lastError = "Remote introuvable"
                api.status = "Arretee : remote introuvable"
                break
            end
            local mode = r:IsA("RemoteFunction") and "invoke" or "fire"
            local ok, res = api.Call(r, args, mode)
            if ok then
                fails = 0
            else
                fails = fails + 1
                api.lastError = tostring(res)
                BF.Notify("Boucle remote : " .. tostring(res), "error")
                if fails >= 3 then
                    api.status = "Arretee apres 3 erreurs"
                    break
                end
            end
            task.wait(math.clamp(tonumber(BF.Flags.farm.interval) or 1, 0.2, 60))
        end
        api.running = false
        BF.Flags.farm.running = false
        if string.sub(api.status, 1, 8) == "En cours" then
            api.status = "Arretee"
        end
    end)
    return true
end

function api.Stop()
    api.running = false
    BF.Flags.farm.running = false
    api.status = "Arretee"
    BF.Save()
end

function api.Restore()
    api.running = false
    BF.Flags.farm.running = false
end

BF.Features.Register("BloxFruits", api)


-- ===== 26_features_serverinfo.lua =====
-- Blox Fruits Menu - 26_features_serverinfo.lua
-- Événements de serveur et commandes remote réelles, tirées du script de référence Redz Hub.
-- Tous les chemins sont résolus dynamiquement : si le build change, le menu affiche une erreur au lieu de planter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local api = {}

-- Événements : plusieurs chemins possibles selon le build (tels qu'observés dans la référence).
api.Locations = {
    { id = "mirage", label = "Mirage Island", paths = { { "_WorldOrigin", "Locations", "Mirage Island" } } },
    {
        id = "kitsune",
        label = "Kitsune Island",
        paths = { { "Map", "KitsuneIsland" }, { "_WorldOrigin", "Locations", "Kitsune Island" } },
    },
    {
        id = "prehistoric",
        label = "Prehistoric Island",
        paths = { { "_WorldOrigin", "Locations", "Prehistoric Island" } },
    },
    { id = "frozen", label = "Frozen Dimension", paths = { { "_WorldOrigin", "Locations", "Frozen Dimension" } } },
}

local MOON = {
    ["http://www.roblox.com/asset/?id=9709149431"] = { 5, "5/5 — Pleine lune" },
    ["http://www.roblox.com/asset/?id=9709149052"] = { 4, "4/5" },
    ["http://www.roblox.com/asset/?id=9709143733"] = { 3, "3/5" },
    ["http://www.roblox.com/asset/?id=9709150401"] = { 2, "2/5" },
    ["http://www.roblox.com/asset/?id=9709149680"] = { 1, "1/5" },
}

local function child(root, name)
    if not root then
        return nil
    end
    local ok, res = pcall(function()
        return root:FindFirstChild(name)
    end)
    return ok and res or nil
end

local function walk(startNode, segments)
    local node = startNode
    for _, seg in ipairs(segments) do
        node = child(node, seg)
        if not node then
            return nil
        end
    end
    return node
end

local function enemies()
    return child(workspace, "Enemies")
end

local function hasEnemy(name)
    return child(enemies(), name) ~= nil
end

local function hasRS(name)
    return child(ReplicatedStorage, name) ~= nil
end

function api.FindLocation(entry)
    for _, path in ipairs(entry.paths) do
        local node = walk(workspace, path)
        if node then
            return node
        end
    end
    return nil
end

function api.FindPart(entry)
    local inst = api.FindLocation(entry)
    if not inst then
        return nil
    end
    if inst:IsA("BasePart") then
        return inst
    end
    if inst:IsA("Model") and inst.PrimaryPart then
        return inst.PrimaryPart
    end
    local ok, part = pcall(function()
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end)
    return ok and part or nil
end

function api.Bosses()
    return {
        ripIndra = hasRS("rip_indra True Form") or hasEnemy("rip_indra"),
        doughKing = hasRS("Dough King") or hasEnemy("Dough King"),
        tyrant = hasEnemy("Tyrant of the Skies"),
        elite = hasRS("Diablo")
            or hasRS("Deandre")
            or hasRS("Urban")
            or hasEnemy("Diablo")
            or hasEnemy("Deandre")
            or hasEnemy("Urban"),
    }
end

function api.Moon()
    -- Référence : World1/2 utilisent Lighting.FantasySky, World3 utilise Lighting.Sky.
    local first, second = "FantasySky", "Sky"
    if api.Sea and api.Sea() == "Sea 3" then
        first, second = "Sky", "FantasySky"
    end
    for _, name in ipairs({ first, second }) do
        local sky = Lighting:FindFirstChild(name)
        if sky and sky:IsA("Sky") then
            local info = MOON[tostring(sky.MoonTextureId or "")]
            if info then
                return info[1], info[2]
            end
        end
    end
    return 0, "Inconnue (0/5)"
end

function api.GameTime()
    local t = math.floor((workspace.DistributedGameTime or 0) + 0.5)
    return string.format("%dh %02dm %02ds", math.floor(t / 3600) % 24, math.floor(t / 60) % 60, t % 60)
end

-- Raccourci vers les remotes connus, via le résolveur déjà présent dans 25_features_bloxfruits.lua.
local function invokePath(path, args, mode)
    local apiBF = BF.Features.BloxFruits
    if not apiBF then
        return false, "Module BloxFruits indisponible."
    end
    local remote, err = apiBF.Resolve(path)
    if not remote then
        return false, tostring(err)
    end
    local ok, res = apiBF.Call(remote, args or {}, mode)
    if ok then
        return true, res
    end
    return false, tostring(res)
end

function api.InvokeComm(args, mode)
    return invokePath("ReplicatedStorage.Remotes.CommF_", args, mode)
end

function api.InvokeJobs(args)
    -- Référence : ReplicatedStorage.Modules.Net["RF/JobsRemoteFunction"].
    local ok, res = invokePath("ReplicatedStorage.Modules.Net.RF/JobsRemoteFunction", args, "invoke")
    if ok then
        return true, res
    end
    -- Repli : ancien chemin cité par une autre partie de la référence.
    return invokePath("ReplicatedStorage.Remotes.RFJobsRemoteFunction", args, "invoke")
end

function api.BonesCheck()
    local ok, res = api.InvokeComm({ "Bones", "Check" })
    if ok then
        return true, tostring(res)
    end
    return false, tostring(res)
end

function api.CakePrince()
    local ok, res = api.InvokeComm({ "CakePrinceSpawner" })
    if not ok then
        return false, tostring(res)
    end
    if type(res) == "string" and #res >= 86 then
        return true, "Tués : " .. string.sub(res, 39, 41)
    end
    return true, "Prêt"
end

function api.EliteProgress()
    local ok, res = api.InvokeComm({ "EliteHunter", "Progress" })
    if ok then
        return true, tostring(res)
    end
    return false, tostring(res)
end

function api.Snapshot()
    local locs = {}
    for _, entry in ipairs(api.Locations) do
        locs[entry.id] = api.FindPart(entry) ~= nil
    end
    local score, label = api.Moon()
    return {
        locations = locs,
        bosses = api.Bosses(),
        moonScore = score,
        moon = label,
        time = api.GameTime(),
    }
end

-- Entrées spéciales (requestEntrance) et détection de mer, d'après le script de référence.
local SEAS = {
    [2753915549] = "Sea 1",
    [85211768715] = "Sea 1",
    [85211729168715] = "Sea 1",
    [4442272183] = "Sea 2",
    [79091703265657] = "Sea 2",
    [7449423635] = "Sea 3",
    [100117331123089] = "Sea 3",
}

local ENTRANCES = {
    ["Sea 1"] = {
        { label = "Sky3", pos = Vector3.new(-7894, 5547, -380) },
        { label = "Sky3Exit", pos = Vector3.new(-4607, 874, -1667) },
        { label = "UnderWater", pos = Vector3.new(61163, 11, 1819) },
        { label = "Underwater City", pos = Vector3.new(61165.19, 0.19, 1897.38) },
        { label = "Pirate Village", pos = Vector3.new(-1242.46, 4.79, 3901.28) },
        { label = "UnderwaterExit", pos = Vector3.new(4050, -1, -1814) },
    },
    ["Sea 2"] = {
        { label = "Swan Mansion", pos = Vector3.new(-390, 332, 673) },
        { label = "Swan Room", pos = Vector3.new(2285, 15, 905) },
        { label = "Cursed Ship", pos = Vector3.new(923, 126, 32852) },
        { label = "Zombie Island", pos = Vector3.new(-6509, 83, -133) },
    },
    ["Sea 3"] = {
        { label = "Hydra Island", pos = Vector3.new(5657.89, 1013.08, -335.5) },
        { label = "Mansion", pos = Vector3.new(-12462, 375, -7552) },
        { label = "Castle", pos = Vector3.new(-5036, 315, -3179) },
        { label = "Temple of Time", pos = Vector3.new(28286, 14897, 103) },
        { label = "Great Tree", pos = Vector3.new(3024.17, 2280.69, -7325.13) },
    },
}

function api.Sea()
    return SEAS[game.PlaceId]
end

function api.Entrances()
    return ENTRANCES[api.Sea() or ""] or {}
end

function api.RequestEntrance(label)
    local entry
    for _, e in ipairs(api.Entrances()) do
        if e.label == label then
            entry = e
            break
        end
    end
    if not entry then
        return false, "Entrée inconnue pour cette mer."
    end
    local ok, res = api.InvokeComm({ "requestEntrance", entry.pos }, "invoke")
    if ok then
        return true, "Entrée demandée : " .. label .. " (le serveur décide si tu peux y accéder)."
    end
    return false, tostring(res)
end

-- Voyage inter-mers : seules les commandes confirmées par le script de référence existent.
local TRAVEL = {
    [2] = { sea = "Sea 2", command = "TravelDressrosa" },
    [3] = { sea = "Sea 3", command = "TravelZou" },
}

function api.Travel(sea)
    local entry = TRAVEL[tonumber(sea) or 0]
    if not entry then
        return false,
            "Aucune commande de voyage confirmée pour cette mer (la référence ne fournit que Sea 2 et Sea 3)."
    end
    if api.Sea() == entry.sea then
        return true, "Tu es déjà en " .. entry.sea .. "."
    end
    local ok, res = api.InvokeComm({ entry.command }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Voyage demandé vers " .. entry.sea .. " (" .. entry.command .. ") : " .. tostring(res)
end

function api.SetTeam(team)
    if team ~= "Pirates" and team ~= "Marines" then
        return false, "Équipe inconnue (Pirates ou Marines)."
    end
    local ok, res = api.InvokeComm({ "SetTeam", team }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Équipe demandée : " .. team .. " : " .. tostring(res)
end

function api.BuyLegendarySword()
    local ok, res = api.InvokeComm({ "LegendarySwordDealer", "2" }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Achat demandé à LegendarySwordDealer : " .. tostring(res)
end

function api.BuyHakiColor()
    local ok, res = api.InvokeComm({ "ColorsDealer", "2" }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Achat demandé à ColorsDealer : " .. tostring(res)
end

-- ===== Progression : points de stats, boutique, race et codes =====
-- Commandes visibles dans les scripts de référence (Banana Hub / Teddy Hub).

local STAT_NAMES = {
    Melee = "Melee",
    Defense = "Defense",
    Sword = "Sword",
    Gun = "Gun",
    ["Blox Fruit"] = "Demon Fruit",
}

function api.StatPoints()
    local plr = game:GetService("Players").LocalPlayer
    local data = plr and plr:FindFirstChild("Data")
    local pts = data and data:FindFirstChild("Points")
    local ok, v = pcall(function()
        return pts and pts.Value
    end)
    return (ok and tonumber(v)) or 0
end

function api.AddPoints(stat, amount)
    local remoteStat = STAT_NAMES[tostring(stat)]
    if not remoteStat then
        return false, "Statistique inconnue."
    end
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then
        return false, "Nombre de points invalide."
    end
    if api.StatPoints() <= 0 then
        return false, "Aucun point de statistique disponible (Data.Points)."
    end
    local ok, res = api.InvokeComm({ "AddPoint", remoteStat, amount }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Points ajoutés (" .. remoteStat .. " ×" .. tostring(amount) .. ") : " .. tostring(res)
end

-- Achats confirmés par les références (le serveur vérifie prix et conditions).
api.ShopItems = {
    { label = "Buso (haki)", args = { "BuyHaki", "Buso" } },
    { label = "Geppo", args = { "BuyHaki", "Geppo" } },
    { label = "Soru", args = { "BuyHaki", "Soru" } },
    { label = "Observation (Ken)", args = { "KenTalk", "Buy" } },
    { label = "Black Leg", args = { "BuyBlackLeg" } },
    { label = "Electro", args = { "BuyElectro" } },
    { label = "Fishman Karate", args = { "BuyFishmanKarate" } },
    { label = "Dragon Claw", args = { "BlackbeardReward", "DragonClaw", "2" } },
    { label = "Superhuman", args = { "BuySuperhuman" } },
    { label = "Death Step", args = { "BuyDeathStep" } },
    { label = "Sharkman Karate", args = { "BuySharkmanKarate" } },
    { label = "Electric Claw", args = { "BuyElectricClaw" } },
    { label = "Dragon Talon", args = { "BuyDragonTalon" } },
    { label = "Godhuman", args = { "BuyGodhuman" } },
    { label = "Sanguine Art", args = { "BuySanguineArt" } },
    { label = "Épée légendaire 1", args = { "LegendarySwordDealer", "1" } },
    { label = "Épée légendaire 2", args = { "LegendarySwordDealer", "2" } },
    { label = "Épée légendaire 3", args = { "LegendarySwordDealer", "3" } },
    { label = "True Triple Katana", args = { "MysteriousMan", "2" } },
    { label = "Reroll de race", args = { "BlackbeardReward", "Reroll", "2" } },
    { label = "Rembourser les stats", args = { "BlackbeardReward", "Refund", "2" } },
}

function api.ShopLabels()
    local out = {}
    for i, item in ipairs(api.ShopItems) do
        out[i] = item.label
    end
    return out
end

function api.ShopBuy(label)
    for _, item in ipairs(api.ShopItems) do
        if item.label == label then
            local ok, res = api.InvokeComm(item.args, "invoke")
            if not ok then
                return false, tostring(res)
            end
            return true, label .. " : " .. tostring(res)
        end
    end
    return false, "Article inconnu."
end

function api.UpgradeRace()
    local ok, res = api.InvokeComm({ "UpgradeRace", "Buy", 2 }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Amélioration de race demandée : " .. tostring(res)
end

function api.ActivateRaceAbility()
    local ok, res = invokePath("ReplicatedStorage.Remotes.CommE", { "ActivateAbility" }, "fire")
    if not ok then
        return false, tostring(res)
    end
    return true, "Capacité de race activée (CommE ActivateAbility)."
end

function api.RaceV4Check()
    local ok, res = api.InvokeComm({ "RaceV4Progress", "Check" }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Race V4 : " .. tostring(res)
end

function api.RaceV4Teleport()
    local ok, res = api.InvokeComm({ "RaceV4Progress", "Teleport" }, "invoke")
    if not ok then
        return false, tostring(res)
    end
    return true, "Téléportation race V4 demandée : " .. tostring(res)
end

-- Codes promotionnels présents dans la référence ; le serveur répond valide/expiré.
api.Codes = {
    "LIGHTNINGABUSE",
    "1LOSTADMIN",
    "ADMINFIGHT",
    "GIFTING_HOURS",
    "NOMOREHACK",
    "BANEXPLOIT",
    "WildDares",
    "BossBuild",
    "GetPranked",
    "EARN_FRUITS",
    "SUB2GAMERROBOT_RESET1",
    "KITT_RESET",
    "Bignews",
    "CHANDLER",
    "Fudd10",
    "fudd10_v2",
    "Sub2UncleKizaru",
    "FIGHT4FRUIT",
    "kittgaming",
    "TRIPLEABUSE",
    "Sub2CaptainMaui",
    "Sub2Fer999",
    "Enyu_is_Pro",
    "Magicbus",
    "JCWK",
    "Starcodeheo",
    "Bluxxy",
    "SUB2GAMERROBOT_EXP1",
    "Sub2NoobMaster123",
    "Sub2Daigrock",
    "Axiore",
    "TantaiGaming",
    "StrawHatMaine",
    "Sub2OfficialNoobie",
    "TheGreatAce",
    "JULYUPDATE_RESET",
    "ADMINHACKED",
    "SEATROLLING",
    "24NOADMIN",
    "ADMIN_TROLL",
    "NEWTROLL",
    "SECRET_ADMIN",
    "staffbattle",
    "NOEXPLOIT",
    "NOOB2ADMIN",
    "CODESLIDE",
    "fruitconcepts",
    "krazydares",
}

function api.RedeemCodes()
    local redeemed, failed = 0, 0
    for _, code in ipairs(api.Codes) do
        local ok = invokePath("ReplicatedStorage.Remotes.Redeem", { code }, nil)
        if ok then
            redeemed = redeemed + 1
        else
            failed = failed + 1
        end
    end
    return true, tostring(redeemed) .. " code(s) envoyé(s), " .. tostring(failed) .. " en échec."
end

BF.Features.Register("ServerInfo", api)


-- ===== 27_features_farm.lua =====
-- Blox Fruits Menu - 27_features_farm.lua
-- Auto farm PNJ réel : cible le mob le plus proche dans workspace.Enemies, se téléporte près de lui
-- et active l'outil équipé. Listes de mobs et noms d'ennemis issus des scripts de référence.

local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local MOBS = {
    ["Sea 1"] = {
        "Bandit",
        "Monkey",
        "Gorilla",
        "Pirate",
        "Brute",
        "Desert Bandit",
        "Desert Officer",
        "Snow Bandit",
        "Snowman",
        "Chief Petty Officer",
        "Sky Bandit",
        "Dark Master",
        "Toga Warrior",
        "Gladiator",
        "Military Soldier",
        "Military Spy",
        "Fishman Warrior",
        "Fishman Commando",
        "God's Guard",
        "Shanda",
        "Royal Squad",
        "Royal Soldier",
        "Galley Pirate",
        "Galley Captain",
    },
    ["Sea 2"] = {
        "Raider",
        "Mercenary",
        "Swan Pirate",
        "Factory Staff",
        "Marine Lieutenant",
        "Marine Captain",
        "Zombie",
        "Vampire",
        "Snow Trooper",
        "Winter Warrior",
        "Lab Subordinate",
        "Horned Warrior",
        "Magma Ninja",
        "Lava Pirate",
        "Ship Deckhand",
        "Ship Engineer",
        "Ship Steward",
        "Ship Officer",
        "Arctic Warrior",
        "Snow Lurker",
        "Sea Soldier",
        "Water Fighter",
    },
    ["Sea 3"] = {
        "Pirate Millionaire",
        "Dragon Crew Warrior",
        "Dragon Crew Archer",
        "Female Islander",
        "Giant Islander",
        "Marine Commodore",
        "Marine Rear Admiral",
        "Fishman Raider",
        "Fishman Captain",
        "Forest Pirate",
        "Mythological Pirate",
        "Jungle Pirate",
        "Musketeer Pirate",
        "Reborn Skeleton",
        "Living Zombie",
        "Demonic Soul",
        "Posessed Mummy",
        "Peanut Scout",
        "Peanut President",
        "Ice Cream Chef",
        "Ice Cream Commander",
        "Cookie Crafter",
        "Cake Guard",
        "Baking Staff",
        "Head Baker",
        "Cocoa Warrior",
        "Chocolate Bar Battler",
        "Sweet Thief",
        "Candy Rebel",
        "Candy Pirate",
        "Snow Demon",
        "Isle Outlaw",
        "Island Boy",
        "Sun-kissed Warrior",
        "Isle Champion",
    },
}

local BOSSES = {
    ["Sea 1"] = {
        "The Gorilla King",
        "Bobby",
        "The Saw",
        "Yeti",
        "Mob Leader",
        "Vice Admiral",
        "Saber Expert",
        "Warden",
        "Chief Warden",
        "Swan",
        "Magma Admiral",
        "Fishman Lord",
        "Wysper",
        "Thunder God",
        "Cyborg",
        "Ice Admiral",
        "Greybeard",
    },
    ["Sea 2"] = {
        "Diamond",
        "Jeremy",
        "Orbitus",
        "Don Swan",
        "Smoke Admiral",
        "Awakened Ice Admiral",
        "Tide Keeper",
        "Darkbeard",
        "Cursed Captain",
        "Order",
    },
    ["Sea 3"] = {
        "Stone",
        "Hydra Leader",
        "Kilo Admiral",
        "Captain Elephant",
        "Beautiful Pirate",
        "Cake Queen",
        "Dough King",
        "Longma",
        "Soul Reaper",
        "rip_indra True Form",
        "rip_indra",
        "Tyrant of the Skies",
    },
}

local api = {
    status = "Arrêté",
    target = nil,
    mode = nil,
    lastError = "",
}

function api.MobList()
    local info = BF.Features.ServerInfo
    local sea = info and info.Sea() or nil
    return MOBS[sea or ""] or {}
end

function api.BossList()
    local info = BF.Features.ServerInfo
    local sea = info and info.Sea() or nil
    return BOSSES[sea or ""] or {}
end

function api.Mode()
    if BF.Flags.farm.autoBoss then
        return "boss"
    end
    if BF.Flags.farm.autoMob then
        return "mob"
    end
    return nil
end

local function enemiesFolder()
    return workspace:FindFirstChild("Enemies")
end

function api.FindTarget(mode)
    local _, _, root = BF.Char()
    if not root then
        return nil, "Personnage indisponible ou mort."
    end
    local enemies = enemiesFolder()
    if not enemies then
        return nil, "Dossier workspace.Enemies introuvable."
    end
    local allowed = nil
    local wanted = tostring(BF.Flags.farm.mob or "Auto")
    if mode == "boss" then
        allowed = {}
        for _, n in ipairs(api.BossList()) do
            allowed[n] = true
        end
        wanted = tostring(BF.Flags.farm.boss or "Auto")
    end
    local best, bestDist = nil, math.huge
    for _, m in ipairs(enemies:GetChildren()) do
        if m:IsA("Model") then
            local okName
            if allowed then
                okName = allowed[m.Name] == true and (wanted == "Auto" or wanted == "" or m.Name == wanted)
            else
                okName = wanted == "Auto" or wanted == "" or m.Name == wanted
            end
            local hum = m:FindFirstChildOfClass("Humanoid")
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if okName and hum and hrp and hum.Health > 0 then
                local d = (hrp.Position - root.Position).Magnitude
                if d < bestDist then
                    best = m
                    bestDist = d
                end
            end
        end
    end
    if not best then
        return nil,
            mode == "boss" and "aucun boss de la mer courante dans workspace.Enemies."
                or "aucun PNJ correspondant dans workspace.Enemies."
    end
    return best, bestDist
end

function api.Reset()
    api.target = nil
    api.mode = nil
    api.lastError = ""
end

local tpAcc, atkAcc = 0, 0
local lastTargetName = nil

-- Destination de farm : ~3 studs sur le côté de la cible et ~4 studs au-dessus, en regardant
-- la cible (direction horizontale : CFrame.lookAt ne reçoit jamais deux points identiques).
local function farmCFrame(enemyRoot, playerRoot)
    local enemyPos = enemyRoot.Position
    local myPos = playerRoot.Position
    local flat = Vector3.new(myPos.X - enemyPos.X, 0, myPos.Z - enemyPos.Z)
    if flat.Magnitude < 0.1 then
        flat = Vector3.new(0, 0, 3)
    else
        flat = flat.Unit * 3
    end
    local dest = enemyPos + flat + Vector3.new(0, 4, 0)
    local look = Vector3.new(enemyPos.X, dest.Y, enemyPos.Z)
    return CFrame.lookAt(dest, look)
end

-- Si aucun outil n'est équipé, prend le premier outil du sac (arme, fruit…).
local function ensureEquippedTool(char, hum)
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        return tool
    end
    if BF.Flags.farm.autoEquip == false then
        return nil
    end
    local ok, res = pcall(function()
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        local cand = backpack and backpack:FindFirstChildOfClass("Tool")
        if not cand then
            return nil
        end
        hum:EquipTool(cand)
        return cand
    end)
    if ok then
        return res
    end
    return nil
end

function api.Init()
    BF.Bind(RunService.Heartbeat, function(dt)
        tpAcc = tpAcc + dt
        atkAcc = atkAcc + dt
        local mode = api.Mode()
        if not mode then
            if lastTargetName ~= nil or api.mode ~= nil then
                api.target = nil
                api.mode = nil
                lastTargetName = nil
                api.status = "Arrêté"
            end
            return
        end
        api.mode = mode

        -- Le farm pilote lui-même la position : on coupe un éventuel maintien de téléportation.
        local teleport = BF.Features.Teleport
        if teleport and teleport.Cancel then
            teleport.Cancel()
        end

        if tpAcc >= 0.1 then
            tpAcc = 0
            local ok, err = pcall(function()
                local mob, distOrErr = api.FindTarget(mode)
                if not mob then
                    api.target = nil
                    lastTargetName = nil
                    api.status = "Aucune cible : " .. tostring(distOrErr)
                    return
                end
                api.target = mob
                lastTargetName = mob.Name
                local _, hum, root = BF.Char()
                if not root or not hum then
                    api.status = "Personnage indisponible."
                    return
                end
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                local mhum = mob:FindFirstChildOfClass("Humanoid")
                if hrp and mhum and mhum.Health > 0 then
                    if BF.Flags.farm.tpToTarget ~= false then
                        root.CFrame = farmCFrame(hrp, root)
                    end
                    api.lastError = ""
                    api.status = string.format(
                        "[%s] %s — %d PV — %d studs",
                        mode == "boss" and "Boss" or "PNJ",
                        mob.Name,
                        math.floor(mhum.Health),
                        math.floor((hrp.Position - root.Position).Magnitude)
                    )
                else
                    api.status = "Cible sans HumanoidRootPart ou Humanoid valide."
                end
            end)
            if not ok then
                api.lastError = tostring(err)
            end
        end

        if BF.Flags.farm.autoAttack ~= false and atkAcc >= 0.15 then
            atkAcc = 0
            local char, hum = BF.Char()
            if char and hum then
                local tool = ensureEquippedTool(char, hum)
                if tool then
                    pcall(function()
                        tool:Activate()
                    end)
                end
            end
        end
    end)
end

function api.Restore()
    api.Reset()
    api.status = "Arrêté"
end

BF.Features.Register("Farm", api)


-- ===== 28_features_actions.lua =====
-- Blox Fruits Menu - 28_features_actions.lua
-- Actions serveur réelles tirées des scripts de référence (commandes présentes dans les extraits fournis).
-- Chaque action passe par les remotes résolus dynamiquement ; en cas d'échec, l'erreur réelle est renvoyée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local api = {}

api.Boats = { "Dinghy", "Sloop", "Grand Brigade", "Lantern", "Guardian", "Beast Hunter", "The Sentinel" }

api.CraftItems = {
    "SharkTooth",
    "TerrorJaw",
    "SharkAnchor",
    "LeviathanCrown",
    "LeviathanShield",
    "LeviathanBoat",
    "LegendaryScroll",
    "MythicalScroll",
}

api.Baits = {
    "Basic Bait",
    "Kelp Bait",
    "Good Bait",
    "Abyssal Bait",
    "Frozen Bait",
    "Epic Bait",
    "Carnivore Bait",
}

local function info()
    return BF.Features.ServerInfo
end

local function netFolder()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    return modules and modules:FindFirstChild("Net") or nil
end

local function netRemote(name, class)
    local folder = netFolder()
    local remote = folder and folder:FindFirstChild(name) or nil
    if remote and remote:IsA(class) then
        return remote
    end
    -- Repli : recherche directe dans ReplicatedStorage.Remotes (ex : RFCraft)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        for _, d in ipairs(remotes:GetDescendants()) do
            if d:IsA(class) then
                if d.Name == name or string.find(d.Name, name, 1, true) then
                    return d
                end
            end
        end
    end
    return nil
end

local function invokeNet(name, args)
    local remote = netRemote(name, "RemoteFunction")
    if not remote then
        return false, "RemoteFunction introuvable : " .. name
    end
    local ok, res = pcall(function()
        return remote:InvokeServer(table.unpack(args or {}))
    end)
    if ok then
        return true, res
    end
    return false, tostring(res)
end

function api.SetSpawnPoint()
    local ok, res = info().InvokeComm({ "SetSpawnPoint" })
    if ok then
        return true, "Point de spawn défini sur la position actuelle."
    end
    return false, tostring(res)
end

local function validName(name)
    return type(name) == "string" and string.match(name, "%S") ~= nil
end

function api.BuyBoat(name)
    if not validName(name) then
        return false, "Sélectionne un bateau."
    end
    local ok, res = info().InvokeComm({ "BuyBoat", name })
    if ok then
        return true, "Achat demandé : " .. name .. " (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.CraftItem(name)
    if not validName(name) then
        return false, "Sélectionne un objet."
    end
    local ok, res = info().InvokeComm({ "CraftItem", "Craft", name })
    if ok then
        return true, "Craft demandé : " .. name .. " (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.CraftBait(name)
    if not validName(name) then
        return false, "Sélectionne un appât."
    end
    local ok, res = invokeNet("RF/Craft", { "Craft", name, {} })
    if ok then
        return true, "Appât demandé : " .. name .. " (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.SellFish()
    local ok, res = invokeNet("RF/JobsRemoteFunction", { "FishingNPC", "SellFish" })
    if ok then
        return true, "Poissons vendus (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.FinishFishingQuest()
    local ok, res = invokeNet("RF/JobsRemoteFunction", { "FishingNPC", "FinishQuest" })
    if ok then
        return true, "Quête de pêche validée (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.PrayKitsuneStatue()
    local ok, res = invokeNet("RF/KitsuneStatuePray", {})
    if ok then
        return true, "Prière envoyée (" .. tostring(res) .. ")"
    end
    return false, tostring(res)
end

function api.TouchKitsuneStatue()
    local remote = netRemote("RE/TouchKitsuneStatue", "RemoteEvent")
    if not remote then
        return false, "RemoteEvent introuvable : RE/TouchKitsuneStatue"
    end
    local ok, err = pcall(function()
        remote:FireServer()
    end)
    if ok then
        return true, "Statue touchée."
    end
    return false, tostring(err)
end

function api.CDKProgress()
    local ok, res = info().InvokeComm({ "CDKQuest", "Progress" })
    if not ok then
        return nil, tostring(res)
    end
    if type(res) == "table" then
        local parts = {}
        for k, v in pairs(res) do
            table.insert(parts, tostring(k) .. "=" .. tostring(v))
        end
        table.sort(parts)
        return #parts > 0 and table.concat(parts, ", ") or "aucune progression"
    end
    return tostring(res)
end

BF.Features.Register("Actions", api)


-- ===== 29_features_raid.lua =====
-- Blox Fruits Menu - 29_features_raid.lua
-- Raids et donjons Blox Fruits : chip, lancement, nettoyage des îles, éveil, déblocages Phoenix/Dough,
-- statut / énergie / voyage de donjon. Identifiants réels issus de la référence BASED Hub
-- (bloxfruits_raid.lua, dump 2753915549 v4630) et du déobf v4630.
-- Chemins résolus dynamiquement ; rien ne s'active au chargement ni en boucle sans action de l'utilisateur.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local api = {}

local FALLBACK_RAIDS = {
    "Flame",
    "Ice",
    "Quake",
    "Light",
    "Dark",
    "Spider",
    "Rumble",
    "Magma",
    "Buddha",
    "Sand",
    "Phoenix",
    "Dough",
}
local FALLBACK_ADVANCED = { Phoenix = true, Dough = true }
local RUN_ATTRS = { "CurrentExploredLevel", "DeadEnemies", "TotalEnemies", "TimeLeft" }

-- État exposé à l'interface (statuts live).
local state = {
    timerOn = false,
    endsAt = nil,
    finishedAt = nil,
    done = 0,
    levelOk = nil,
    unlocked = {},
    last = "Aucun raid lancé.",
    answer = "",
    awaken = "Non vérifié.",
    unlock = "Non vérifié.",
    dungeon = "Non vérifié.",
    status = "Arrêté",
    lastError = "",
    active = false,
    deaths = 0,
    buyAgainAt = 0,
    pressAt = 0,
    tpAcc = 0,
    atkAcc = 0,
}
api.State = state

local raidEventBound = false
local wasRaiding = false
local wasDead = false

local function now()
    local ok, t = pcall(function()
        return workspace:GetServerTimeNow()
    end)
    if ok and type(t) == "number" then
        return t
    end
    return os.clock()
end

local function fmtTime(seconds)
    seconds = math.max(0, math.floor((seconds or 0) + 0.5))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- Le timer serveur (StartTimer) peut expirer sans signal Finished : on le clôture proprement.
local function refreshTimer()
    if state.timerOn and state.endsAt and now() >= state.endsAt then
        state.timerOn = false
        state.endsAt = nil
        state.finishedAt = now()
        state.done = state.done + 1
        state.last = "Timer de raid écoulé."
    end
end

local function invokeComm(args, mode)
    local info = BF.Features.ServerInfo
    if not info or not info.InvokeComm then
        return false, "Module ServerInfo indisponible."
    end
    return info.InvokeComm(args, mode)
end

-- Texte lisible d'une réponse serveur : phrase, nombre, ou table de dialogue ({ Text = { "..." } }).
local function describe(value)
    if type(value) == "table" then
        if type(value.Text) == "table" then
            return tostring(value.Text[1])
        end
        if value.Text ~= nil then
            return tostring(value.Text)
        end
        local ok, encoded = pcall(function()
            return HttpService:JSONEncode(value)
        end)
        if ok and type(encoded) == "string" and encoded ~= "{}" then
            return encoded
        end
        return "table"
    end
    if value == nil then
        return "aucune réponse"
    end
    return tostring(value)
end

-- ===================== Outils tenus (sac + personnage) =====================

local function containers()
    local out = {}
    local char = LocalPlayer.Character
    if char then
        table.insert(out, char)
    end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        table.insert(out, backpack)
    end
    return out
end

function api.FindTool(name)
    for _, box in ipairs(containers()) do
        for _, c in ipairs(box:GetChildren()) do
            if c:IsA("Tool") and c.Name == name then
                return c
            end
        end
    end
    return nil
end

function api.HasChip()
    return api.FindTool("Special Microchip") ~= nil
end

-- Fruit physique porté (outil avec EatRemote) : le scientifique peut le prendre contre un chip.
function api.FruitCarried()
    for _, box in ipairs(containers()) do
        for _, c in ipairs(box:GetChildren()) do
            if c:IsA("Tool") and c:FindFirstChild("EatRemote") then
                return c
            end
        end
    end
    return nil
end

-- ===================== Liste des raids =====================

-- ReplicatedStorage.Raids (ModuleScript) expose raids / advancedRaids ; repli : liste du déobf v4630.
function api.RaidList()
    local out, seen = {}, {}
    local module = ReplicatedStorage:FindFirstChild("Raids")
    if module then
        local ok, res = pcall(function()
            if type(require) == "function" and module:IsA("ModuleScript") then
                return require(module)
            end
            return nil
        end)
        if ok and type(res) == "table" then
            for _, listName in ipairs({ "raids", "advancedRaids" }) do
                local list = res[listName]
                if type(list) == "table" then
                    for _, raw in ipairs(list) do
                        local name = tostring(raw)
                        if name ~= "" and not seen[name] then
                            seen[name] = true
                            table.insert(out, { name = name, advanced = listName == "advancedRaids" })
                        end
                    end
                end
            end
        end
    end
    if #out == 0 then
        for _, name in ipairs(FALLBACK_RAIDS) do
            table.insert(out, { name = name, advanced = FALLBACK_ADVANCED[name] == true })
        end
    end
    return out
end

function api.RaidNames()
    local names = {}
    for _, row in ipairs(api.RaidList()) do
        table.insert(names, row.name)
    end
    return names
end

function api.IsAdvanced(name)
    for _, row in ipairs(api.RaidList()) do
        if row.name == name then
            return row.advanced
        end
    end
    return false
end

-- ===================== État du raid (timer serveur + attribut) =====================

local function bindRaidEvent()
    if raidEventBound then
        return
    end
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local event = remotes and remotes:FindFirstChild("Raids")
    if not (event and event:IsA("RemoteEvent")) then
        return
    end
    raidEventBound = true
    -- Main/UIController.luau : Remotes.Raids envoie "StartTimer"(seconds, startedAt) et "Finished".
    BF.Bind(event.OnClientEvent, function(kind, seconds, startedAt)
        if kind == "StartTimer" then
            local late = 0
            if type(startedAt) == "number" then
                local okTime, serverNow = pcall(function()
                    return workspace:GetServerTimeNow()
                end)
                if okTime and type(serverNow) == "number" then
                    late = serverNow - startedAt
                end
            end
            state.timerOn = true
            state.endsAt = now() + math.max(1, (tonumber(seconds) or 0) - late)
            state.finishedAt = nil
            state.last = "Raid démarré (timer serveur)."
        elseif kind == "Finished" then
            refreshTimer()
            if state.timerOn then
                state.done = state.done + 1
            end
            state.timerOn = false
            state.endsAt = nil
            state.finishedAt = now()
            state.last = "Raid terminé (signal serveur)."
        end
    end)
end

function api.IsRaiding()
    refreshTimer()
    local mark = nil
    pcall(function()
        mark = LocalPlayer:GetAttribute("IslandRaiding")
    end)
    if mark ~= nil and mark ~= false then
        return true
    end
    return state.timerOn
end

function api.TimeLeft()
    refreshTimer()
    if not (state.timerOn and state.endsAt) then
        return nil
    end
    return math.max(0, state.endsAt - now())
end

function api.RaidLine()
    local where = "Pas en raid"
    if api.IsRaiding() then
        local left = api.TimeLeft()
        if left then
            where = "En raid — " .. fmtTime(left) .. " restantes"
        else
            where = "En raid"
        end
    end
    return where
        .. "  ·  chip "
        .. (api.HasChip() and "tenu" or "aucun")
        .. "  ·  "
        .. tostring(state.done)
        .. " raid(s) terminé(s)  ·  "
        .. tostring(state.last)
end

-- ===================== Chip, niveau et déblocages =====================

-- MysteriousScientist.luau : RaidsNpc Check -> 0 (niveau < 1100) ou map des raids avancés débloqués.
function api.Check()
    bindRaidEvent()
    local ok, res = invokeComm({ "RaidsNpc", "Check" })
    if not ok then
        state.lastError = tostring(res)
        state.last = "RaidsNpc Check : " .. tostring(res)
        return false, state.last
    end
    state.lastError = ""
    if res == 0 or res == false then
        state.levelOk = false
        state.unlocked = {}
        state.last = "Niveau 1100 requis (RaidsNpc Check → 0)."
        return true, state.last
    end
    if res == nil then
        state.last = "RaidsNpc Check : aucune réponse."
        return false, state.last
    end
    state.levelOk = true
    state.unlocked = {}
    if type(res) == "table" then
        for name, unlocked in pairs(res) do
            state.unlocked[tostring(name)] = unlocked and true or false
        end
        local names = {}
        for name, unlocked in pairs(state.unlocked) do
            if unlocked then
                table.insert(names, name)
            end
        end
        table.sort(names)
        state.last = "Niveau OK. Raids avancés débloqués : "
            .. (#names > 0 and table.concat(names, ", ") or "aucun")
            .. "."
    else
        state.last = "Niveau OK (RaidsNpc Check → " .. describe(res) .. ")."
    end
    return true, state.last
end

-- MysteriousScientist.luau : RaidsNpc Select <raid> -> 1 acheté, 0 niveau 1100, ou phrase du serveur.
-- Coût : 100 000 Beli (normal) ou 1 000 Fragments (avancé). Refusé si un fruit physique est porté.
function api.BuyChip(name)
    name = BF.Trim(name or "")
    if name == "" then
        return false, "Choisis un raid."
    end
    local known = false
    for _, raidName in ipairs(api.RaidNames()) do
        if raidName == name then
            known = true
            break
        end
    end
    if not known then
        return false, "Raid inconnu : " .. name
    end
    if state.levelOk == false then
        return false, "Niveau 1100 requis (vérifié via RaidsNpc Check)."
    end
    local advanced = api.IsAdvanced(name)
    if advanced and state.unlocked[name] == false then
        return false, name .. " (raid avancé) n'est pas débloqué."
    end
    local fruit = api.FruitCarried()
    if fruit then
        return false,
            "Un fruit physique est porté ("
                .. fruit.Name
                .. ") : le scientifique pourrait le prendre. Range-le d'abord."
    end
    local ok, res = invokeComm({ "RaidsNpc", "Select", name })
    if not ok then
        state.lastError = tostring(res)
        return false, "RaidsNpc Select : " .. tostring(res)
    end
    state.lastError = ""
    if res == 1 then
        state.answer = "Chip acheté."
        state.last = name .. " : chip acheté (" .. (advanced and "1 000 Fragments" or "100 000 Beli") .. ")."
        return true, state.last
    elseif res == 0 then
        state.answer = "Niveau 1100 requis."
        state.last = name .. " : niveau 1100 requis (Select → 0)."
        return false, state.last
    end
    state.answer = describe(res)
    state.last = name .. " : " .. state.answer
    return false, state.last
end

-- SickScientist.luau : Check -> truthy tant qu'il a besoin de soins ; CakeScientist.luau : Check -> truthy une fois libéré.
function api.UnlockStatus()
    local parts = {}
    local okR, msgR = api.Check()
    if okR then
        parts[#parts + 1] = state.levelOk and "Niveau 1100 : OK" or "Niveau 1100 : non"
        if state.levelOk then
            local names = {}
            for name, unlocked in pairs(state.unlocked) do
                if unlocked then
                    table.insert(names, name)
                end
            end
            table.sort(names)
            parts[#parts + 1] = "avancés débloqués : " .. (#names > 0 and table.concat(names, ", ") or "aucun")
        end
    else
        parts[#parts + 1] = msgR
    end

    local okS, sick = invokeComm({ "SickScientist", "Check" })
    if okS then
        parts[#parts + 1] = "SickScientist : "
            .. (sick and "à soigner (Check → true)" or "rien à signaler (Check → false)")
    else
        parts[#parts + 1] = "SickScientist : " .. tostring(sick)
    end

    local okC, cake = invokeComm({ "CakeScientist", "Check" })
    if okC then
        local label = cake and "libéré" or "pas encore libéré"
        if cake then
            label = label .. (api.FindTool("Red Key") and " (Red Key tenue)" or " (sans Red Key)")
        end
        parts[#parts + 1] = "CakeScientist : " .. label
    else
        parts[#parts + 1] = "CakeScientist : " .. tostring(cake)
    end

    state.unlock = table.concat(parts, "  ·  ")
    return true, state.unlock
end

-- SickScientist.luau : ("SickScientist", "Heal") -> 1 soigné, sinon phrase du serveur.
function api.HealSick()
    local ok, res = invokeComm({ "SickScientist", "Heal" })
    if not ok then
        state.lastError = tostring(res)
        state.unlock = "SickScientist Heal : " .. tostring(res)
        return false, state.unlock
    end
    state.lastError = ""
    if res == 1 then
        state.unlock = "Sick Scientist soigné : le chip Phoenix est disponible chez lui."
        return true, state.unlock
    end
    state.unlock = "SickScientist Heal : " .. describe(res)
    return false, state.unlock
end

-- CakeScientist.luau : libéré + Red Key tenue + pas de fruit physique, puis ("RaidsNpc", "Select", "Dough").
function api.UnlockDough()
    local okC, cake = invokeComm({ "CakeScientist", "Check" })
    if not okC then
        state.unlock = "CakeScientist Check : " .. tostring(cake)
        return false, state.unlock
    end
    if not cake then
        state.unlock = "Le Cake Scientist n'est pas encore libéré (battre le Dough King d'abord)."
        return false, state.unlock
    end
    if not api.FindTool("Red Key") then
        state.unlock = "Aucune Red Key en poche."
        return false, state.unlock
    end
    local fruit = api.FruitCarried()
    if fruit then
        state.unlock = "Un fruit physique est porté (" .. fruit.Name .. ") : range-le d'abord."
        return false, state.unlock
    end
    local ok, res = invokeComm({ "RaidsNpc", "Select", "Dough" })
    if not ok then
        state.unlock = "RaidsNpc Select Dough : " .. tostring(res)
        return false, state.unlock
    end
    if res == 1 then
        state.unlock = "Chip Dough acheté (1 000 Fragments)."
        return true, state.unlock
    elseif res == 0 then
        state.unlock = "Niveau 1100 requis (Select Dough → 0)."
        return false, state.unlock
    end
    state.unlock = "Dough : " .. describe(res)
    return false, state.unlock
end

-- ===================== Éveil (MysteriousEntity) =====================

-- ("Awakener", "Check") -> 0 pas dans la salle, 1 fruit non éveillable, { Key, Cost }, ou rien.
function api.AwakenCheck()
    local ok, res = invokeComm({ "Awakener", "Check" })
    if not ok then
        state.lastError = tostring(res)
        state.awaken = "Awakener Check : " .. tostring(res)
        return false, state.awaken
    end
    state.lastError = ""
    if res == 0 then
        state.awaken = "Pas dans la salle d'éveil (Check → 0)."
    elseif res == 1 then
        state.awaken = "Ce fruit ne peut pas être éveillé (Check → 1)."
    elseif type(res) == "table" then
        state.awaken = "Prochain skill : "
            .. tostring(res.Key or "?")
            .. " — coût "
            .. tostring(res.Cost or "?")
            .. " Fragments."
    elseif res == nil then
        state.awaken = "Tout est déjà éveillé (Check → aucune réponse)."
    else
        state.awaken = "Awakener Check → " .. describe(res)
    end
    return true, state.awaken
end

-- ("Awakener", "Awaken") -> 1 éveillé, 0 pas assez de Fragments. -> ok, message, éveillé?
function api.Awaken()
    local ok, res = invokeComm({ "Awakener", "Awaken" })
    if not ok then
        state.lastError = tostring(res)
        state.awaken = "Awakener Awaken : " .. tostring(res)
        return false, state.awaken, false
    end
    state.lastError = ""
    if res == 1 then
        state.awaken = "Compétence éveillée (Awaken → 1)."
        return true, state.awaken, true
    elseif res == 0 then
        state.awaken = "Pas assez de Fragments (Awaken → 0)."
        return true, state.awaken, false
    end
    state.awaken = "Awaken : " .. describe(res)
    return true, state.awaken, false
end

-- ("Awakener", "Teleport") -> 1 retour hors de la salle, 0 pas dans la salle.
function api.AwakenTeleport()
    local ok, res = invokeComm({ "Awakener", "Teleport" })
    if not ok then
        state.lastError = tostring(res)
        state.awaken = "Awakener Teleport : " .. tostring(res)
        return false, state.awaken
    end
    state.lastError = ""
    if res == 1 then
        state.awaken = "Retour hors de la salle d'éveil (Teleport → 1)."
        return true, state.awaken
    elseif res == 0 then
        state.awaken = "Pas dans la salle d'éveil (Teleport → 0)."
        return true, state.awaken
    end
    state.awaken = "Teleport : " .. describe(res)
    return true, state.awaken
end

local function autoAwaken()
    for _ = 1, 5 do
        local ok, info = invokeComm({ "Awakener", "Check" })
        if not ok then
            state.awaken = "Auto éveil : " .. tostring(info)
            return
        end
        if type(info) ~= "table" then
            if info == 0 then
                state.awaken = "Auto éveil : pas dans la salle d'éveil."
            elseif info == 1 then
                state.awaken = "Auto éveil : ce fruit ne peut pas être éveillé."
            else
                state.awaken = "Auto éveil : tout est déjà éveillé."
            end
            return
        end
        local okA, msg, awakened = api.Awaken()
        if not (okA and awakened) then
            return
        end
        state.last = "Auto éveil : " .. tostring(msg)
    end
end

-- ===================== Donjon =====================

local function netRemoteNamed(name, class)
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local folder = modules and modules:FindFirstChild("Net")
    if folder then
        for _, key in ipairs({ "RF/" .. name, "RE/" .. name, name }) do
            local remote = folder:FindFirstChild(key)
            if remote and remote:IsA(class) then
                return remote
            end
        end
        local suffix = "/" .. name
        for _, d in ipairs(folder:GetDescendants()) do
            if d:IsA(class) then
                if d.Name == name or string.sub(d.Name, -#suffix) == suffix then
                    return d
                end
            end
        end
    end
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local suffix = "/" .. name
        for _, d in ipairs(remotes:GetDescendants()) do
            if d:IsA(class) and (d.Name == name or string.sub(d.Name, -#suffix) == suffix) then
                return d
            end
        end
    end
    return nil
end

-- NPCCallbacks.luau : workspace:GetAttribute("MAP") == "Dungeons" dans le donjon.
function api.InDungeon()
    local ok, map = pcall(function()
        return workspace:GetAttribute("MAP")
    end)
    return ok and map == "Dungeons"
end

local function hasRunAttr(node)
    if not node then
        return false
    end
    for _, key in ipairs(RUN_ATTRS) do
        local ok, value = pcall(function()
            return node:GetAttribute(key)
        end)
        if ok and value ~= nil then
            return true
        end
    end
    return false
end

-- DungeonClient.luau : ReplicatedStorage.DungeonReplicationObjects contient un objet nommé
-- LocalPlayer:GetAttribute("ExplorerGUID") ; le dossier de run est mark.Parent.Parent.
function api.DungeonRun()
    local guid = nil
    pcall(function()
        guid = LocalPlayer:GetAttribute("ExplorerGUID")
    end)
    if guid == nil or tostring(guid) == "" then
        return nil, "ExplorerGUID absent sur le joueur."
    end
    local objects = ReplicatedStorage:FindFirstChild("DungeonReplicationObjects")
    if not objects then
        return nil, "ReplicatedStorage.DungeonReplicationObjects introuvable."
    end
    local mark = objects:FindFirstChild(tostring(guid), true)
    if not mark then
        return nil, "Objet de run introuvable pour ExplorerGUID=" .. tostring(guid) .. "."
    end
    local candidates = {}
    local node = mark
    for _ = 1, 6 do
        if not node then
            break
        end
        table.insert(candidates, node)
        node = node.Parent
    end
    if mark.Parent and mark.Parent.Parent then
        table.insert(candidates, 1, mark.Parent.Parent)
    end
    for _, candidate in ipairs(candidates) do
        if hasRunAttr(candidate) then
            return candidate, nil
        end
    end
    if mark.Parent and mark.Parent.Parent then
        return mark.Parent.Parent, nil
    end
    return nil, "Dossier de run introuvable autour de l'objet ExplorerGUID."
end

function api.DungeonRunLine()
    local inDungeon = api.InDungeon()
    local folder, err = api.DungeonRun()
    if not folder then
        if inDungeon then
            return "Dans le donjon — " .. tostring(err or "aucune run trouvée.")
        end
        return "Pas dans un donjon."
    end
    local function attr(name)
        local ok, value = pcall(function()
            return folder:GetAttribute(name)
        end)
        if ok and value ~= nil then
            return tostring(value)
        end
        return "?"
    end
    return string.format(
        "Donjon%s — étage %s · %s/%s ennemis · %s s restantes",
        inDungeon and "" or " (hors carte)",
        attr("CurrentExploredLevel"),
        attr("DeadEnemies"),
        attr("TotalEnemies"),
        attr("TimeLeft")
    )
end

-- Modules.Net["RF/DungeonNPCNetworkFunction"] : TeleportToDungeonHub(false), GetDungeonEnergy, TeleportBack.
function api.DungeonCall(...)
    local args = { ... }
    local remote = netRemoteNamed("DungeonNPCNetworkFunction", "RemoteFunction")
    if not remote then
        state.dungeon = "DungeonNPCNetworkFunction introuvable (Modules.Net ou Remotes)."
        return false, state.dungeon
    end
    local ok, res = pcall(function()
        return remote:InvokeServer(table.unpack(args))
    end)
    if not ok then
        state.lastError = tostring(res)
        state.dungeon = tostring(args[1] or "appel") .. " : " .. tostring(res)
        return false, state.dungeon
    end
    state.lastError = ""
    state.dungeon = tostring(args[1] or "appel") .. " → " .. describe(res)
    return true, state.dungeon
end

-- DungeonShared.DataRemote:InvokeServer("GetData") -> { CurrentEnergy, DataForDungeonTypes = { [type] = { MaxFloorReached } } }.
function api.DungeonData()
    local shared = ReplicatedStorage:FindFirstChild("DungeonShared")
    local data = shared and shared:FindFirstChild("DataRemote")
    if not (data and data:IsA("RemoteFunction")) then
        state.dungeon = "DungeonShared.DataRemote introuvable."
        return false, state.dungeon
    end
    local ok, res = pcall(function()
        return data:InvokeServer("GetData")
    end)
    if not ok then
        state.lastError = tostring(res)
        state.dungeon = "GetData : " .. tostring(res)
        return false, state.dungeon
    end
    state.lastError = ""
    if type(res) ~= "table" then
        state.dungeon = "GetData → " .. describe(res)
        return true, state.dungeon
    end
    local parts = {}
    if res.CurrentEnergy ~= nil then
        table.insert(parts, "Énergie : " .. tostring(res.CurrentEnergy))
    end
    if type(res.DataForDungeonTypes) == "table" then
        local kinds = {}
        for kind in pairs(res.DataForDungeonTypes) do
            table.insert(kinds, tostring(kind))
        end
        table.sort(kinds)
        for _, kind in ipairs(kinds) do
            local row = res.DataForDungeonTypes[kind]
            local maxFloor = type(row) == "table" and row.MaxFloorReached or nil
            table.insert(parts, kind .. " : étage max " .. tostring(maxFloor ~= nil and maxFloor or "?"))
        end
    end
    state.dungeon = #parts > 0 and table.concat(parts, "  ·  ") or ("GetData → " .. describe(res))
    return true, state.dungeon
end

function api.DungeonInfo()
    local okData, msgData = api.DungeonData()
    local okEnergy, msgEnergy = api.DungeonCall("GetDungeonEnergy")
    state.dungeon = tostring(msgData) .. "  ·  " .. tostring(msgEnergy)
    return okData or okEnergy, state.dungeon
end

-- ServerBrowser / NPCCallbacks : ("TeleportToDungeonHub", false) ; actif à partir du niveau 1100 côté serveur.
function api.DungeonHub()
    return api.DungeonCall("TeleportToDungeonHub", false)
end

function api.DungeonBack()
    if not api.InDungeon() then
        state.dungeon = "Pas dans le donjon : retour inutile."
        return false, state.dungeon
    end
    return api.DungeonCall("TeleportBack")
end

-- ===================== Auto raid (opt-in, Heartbeat) =====================

local function partPosition(node)
    if not node then
        return nil
    end
    if node:IsA("BasePart") then
        return node.Position
    end
    if node:IsA("Model") then
        local ok, pivot = pcall(function()
            return node:GetPivot()
        end)
        if ok and pivot and pivot.Position then
            return pivot.Position
        end
        local primary = node.PrimaryPart
        if primary then
            return primary.Position
        end
    end
    return nil
end

-- LEAD (scripts publics, absent du code client) : _WorldOrigin.Locations enfants "Island N".
local function newestIsland(from)
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local folder = origin and origin:FindFirstChild("Locations")
    if not folder then
        return nil
    end
    local best, bestN, bestPos
    local fallback, fallbackN, fallbackPos
    for _, c in ipairs(folder:GetChildren()) do
        local n = tonumber(string.match(c.Name, "^Island (%d+)$"))
        if n then
            local pos = partPosition(c)
            if pos then
                if (pos - from).Magnitude <= 5000 and (not bestN or n > bestN) then
                    best, bestN, bestPos = c, n, pos
                end
                if not fallbackN or n > fallbackN then
                    fallback, fallbackN, fallbackPos = c, n, pos
                end
            end
        end
    end
    if best then
        return best, bestN, bestPos
    end
    return fallback, fallbackN, fallbackPos
end

local function nearestEnemy(from, radius)
    local folder = workspace:FindFirstChild("Enemies")
    if not folder then
        return nil
    end
    local best, bestDist = nil, radius
    for _, m in ipairs(folder:GetChildren()) do
        if m:IsA("Model") then
            local hum = m:FindFirstChildOfClass("Humanoid")
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local d = (hrp.Position - from).Magnitude
                if d <= bestDist then
                    best, bestDist = m, d
                end
            end
        end
    end
    return best, bestDist
end

local function attackCFrame(enemyRoot, playerRoot)
    local enemyPos = enemyRoot.Position
    local myPos = playerRoot.Position
    local flat = Vector3.new(myPos.X - enemyPos.X, 0, myPos.Z - enemyPos.Z)
    if flat.Magnitude < 0.1 then
        flat = Vector3.new(0, 0, 3)
    else
        flat = flat.Unit * 3
    end
    local dest = enemyPos + flat + Vector3.new(0, 4, 0)
    return CFrame.lookAt(dest, Vector3.new(enemyPos.X, dest.Y, enemyPos.Z))
end

-- Première arme du sac (ignore le chip, la Red Key et les fruits).
local function ensureTool(char, hum)
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        return tool
    end
    if BF.Flags.raid.autoEquip == false then
        return nil
    end
    local ok, res = pcall(function()
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not backpack then
            return nil
        end
        local cand = nil
        for _, c in ipairs(backpack:GetChildren()) do
            if
                c:IsA("Tool")
                and c.Name ~= "Special Microchip"
                and c.Name ~= "Red Key"
                and not c:FindFirstChild("EatRemote")
            then
                cand = c
                break
            end
        end
        if not cand then
            return nil
        end
        hum:EquipTool(cand)
        return cand
    end)
    if ok then
        return res
    end
    return nil
end

-- LEAD : bouton de départ public Map.RaidSummon2 / RaidSummon (ClickDetector), ex. CircleIsland ou Boat Castle.
local function findRaidButton()
    local map = workspace:FindFirstChild("Map")
    if not map then
        return nil
    end
    for _, name in ipairs({ "RaidSummon2", "RaidSummon" }) do
        local model = map:FindFirstChild(name, true)
        if model then
            local click = model:FindFirstChildWhichIsA("ClickDetector", true)
            if click then
                return click, model
            end
        end
    end
    return nil
end

local function cancelTeleportHold()
    local teleport = BF.Features.Teleport
    if teleport and teleport.Cancel then
        teleport.Cancel()
    end
end

local function failRaid(reason)
    BF.Flags.raid.running = false
    state.active = false
    state.tpAcc = 0
    state.atkAcc = 0
    state.status = reason
    state.last = reason
    BF.Save()
    BF.Notify("Auto raid : " .. reason, "warn")
end

local function raidTick(dt)
    if BF.Flags.raid.running ~= true then
        if state.active then
            state.active = false
            state.status = "Arrêté"
            state.deaths = 0
            state.tpAcc = 0
            state.atkAcc = 0
        end
        wasRaiding = false
        wasDead = false
        return
    end
    state.active = true
    state.lastError = ""

    local raidingNow = api.IsRaiding()
    if raidingNow and not wasRaiding then
        state.deaths = 0
    end
    local justFinished = wasRaiding and not raidingNow
    wasRaiding = raidingNow

    if justFinished then
        state.deaths = 0
        state.finishedAt = now()
        state.status = "Raid terminé — traitement de l'après-raid."
        if BF.Flags.raid.autoAwaken == true or BF.Flags.raid.autoLeave == true then
            task.spawn(function()
                if BF.Flags.raid.autoAwaken == true then
                    pcall(autoAwaken)
                end
                if BF.Flags.raid.autoLeave == true then
                    pcall(function()
                        invokeComm({ "Awakener", "Teleport" })
                    end)
                end
            end)
        end
    end

    local char, hum, root = BF.Char()
    if not char or not hum or not root or hum.Health <= 0 then
        wasDead = true
        if raidingNow then
            state.status = "Raid : personnage mort, attente du retour..."
        else
            state.status = "Personnage indisponible ou mort."
        end
        return
    end
    if wasDead then
        wasDead = false
        if raidingNow then
            state.deaths = state.deaths + 1
            if state.deaths >= 3 then
                failRaid("3 morts de suite pendant le raid : auto raid désactivé.")
                return
            end
        end
    end

    if not raidingNow then
        if api.HasChip() then
            if BF.Flags.raid.pressButton == true then
                if now() >= (state.pressAt or 0) then
                    state.pressAt = now() + 2
                    local click, model = findRaidButton()
                    if type(fireclickdetector) ~= "function" then
                        state.status = "Chip tenu : fireclickdetector indisponible — appuie sur le bouton à la main."
                    elseif not click then
                        state.status =
                            "Chip tenu : bouton RaidSummon2/RaidSummon introuvable ici — appuie à la main."
                    else
                        cancelTeleportHold()
                        local pos = partPosition(click.Parent) or partPosition(model)
                        if pos then
                            root.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
                        end
                        local okClick, errClick = pcall(fireclickdetector, click)
                        if okClick then
                            state.status = "Chip tenu : bouton de raid actionné (fireclickdetector)."
                        else
                            state.status = "fireclickdetector a échoué : " .. tostring(errClick)
                        end
                    end
                end
            else
                state.status = "Chip tenu : appuie sur le bouton de raid pour lancer (ou active l'appui auto)."
            end
        elseif BF.Flags.raid.autoBuy == true then
            if now() >= (state.buyAgainAt or 0) then
                local selected = tostring(BF.Flags.raid.name or "Flame")
                local ok, msg = api.BuyChip(selected)
                if ok then
                    state.status = "Chip acheté (" .. selected .. ") — lancement en attente."
                else
                    state.buyAgainAt = now() + 600
                    state.lastError = tostring(msg)
                    state.status = "Achat auto impossible : " .. tostring(msg)
                end
            else
                state.status = "Achat auto en pause (" .. tostring(math.ceil(state.buyAgainAt - now())) .. " s)."
            end
        else
            if state.finishedAt and now() - state.finishedAt < 8 then
                state.status = "Raid terminé — chip absent : achète-le ou active l'achat auto."
            else
                state.status = "Chip absent : achète-le ou active l'achat auto."
            end
        end
        return
    end

    cancelTeleportHold()
    local tpAcc = (state.tpAcc or 0) + dt
    local atkAcc = (state.atkAcc or 0) + dt
    state.tpAcc = tpAcc
    state.atkAcc = atkAcc

    if tpAcc >= 0.1 then
        state.tpAcc = 0
        local radius = tonumber(BF.Flags.raid.radius) or 3000
        local enemy = nearestEnemy(root.Position, radius)
        local enemyRoot = enemy and enemy:FindFirstChild("HumanoidRootPart")
        if enemy and enemyRoot then
            if BF.Flags.raid.tpToTarget ~= false then
                root.CFrame = attackCFrame(enemyRoot, root)
            end
            local enemyHum = enemy:FindFirstChildOfClass("Humanoid")
            state.status =
                string.format("Raid : %s — %d PV", enemy.Name, enemyHum and math.floor(enemyHum.Health) or 0)
        else
            local island, n, pos = newestIsland(root.Position)
            if island and pos then
                if BF.Flags.raid.tpToTarget ~= false then
                    local height = tonumber(BF.Flags.raid.height) or 30
                    root.CFrame = CFrame.new(pos + Vector3.new(0, height, 0))
                end
                state.status = "Raid : île " .. tostring(n) .. " — aucun ennemi à portée."
            else
                state.status = "Raid : aucun ennemi à portée ni île trouvée."
            end
        end
    end

    if BF.Flags.raid.autoAttack ~= false and atkAcc >= 0.15 then
        state.atkAcc = 0
        local tool = ensureTool(char, hum)
        if tool then
            pcall(function()
                tool:Activate()
            end)
        end
    end
end

function api.Stop()
    BF.Flags.raid.running = false
    state.active = false
    state.status = "Arrêté"
    state.lastError = ""
    state.deaths = 0
    state.tpAcc = 0
    state.atkAcc = 0
    wasDead = false
end

function api.Reset()
    state.buyAgainAt = 0
    state.pressAt = 0
    state.finishedAt = nil
    state.tpAcc = 0
    state.atkAcc = 0
    state.deaths = 0
    state.lastError = ""
end

function api.Init()
    bindRaidEvent()
    BF.Bind(RunService.Heartbeat, function(dt)
        local ok, err = pcall(raidTick, dt)
        if not ok then
            state.lastError = tostring(err)
            state.status = "Erreur : " .. tostring(err)
        end
    end)
end

function api.Restore()
    BF.Flags.raid.running = false
    BF.Flags.raid.autoBuy = false
    BF.Flags.raid.pressButton = false
    BF.Flags.raid.autoAwaken = false
    BF.Flags.raid.autoLeave = false
    state.active = false
    state.status = "Arrêté"
    state.lastError = ""
    state.deaths = 0
    state.tpAcc = 0
    state.atkAcc = 0
    wasRaiding = false
    wasDead = false
end

BF.Features.Register("Raid", api)


-- ===== 2B_features_collect.lua =====
-- DarkNight - 2B_features_collect.lua
-- Collecte automatique : coffres (CollectionService "_ChestTagged"), baies ("BerryBush"),
-- fruits au sol (objets dont le nom contient "Fruit" et qui ont un Handle) et auto-attaque.
-- Chemins repris des scripts de référence ; aucune valeur inventée, tout est optionnel.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local api = {}
local acc = 0
local status = "Prêt."
local counters = { chests = 0, berries = 0, fruits = 0, attacks = 0 }

local function getRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart") or nil
end

function api.FindChest(maxDist)
    local root = getRoot()
    if not root then
        return nil
    end
    local best, bestDist = nil, tonumber(maxDist) or math.huge
    for _, chest in ipairs(CollectionService:GetTagged("_ChestTagged")) do
        local ok, pivot = pcall(function()
            return chest:GetPivot()
        end)
        local disabled = false
        pcall(function()
            disabled = chest:GetAttribute("IsDisabled") == true
        end)
        if ok and pivot and not disabled then
            local d = (pivot.Position - root.Position).Magnitude
            if d < bestDist then
                best, bestDist = chest, d
            end
        end
    end
    return best, bestDist
end

function api.FindFruit(maxDist)
    local root = getRoot()
    if not root then
        return nil
    end
    local best, bestDist = nil, tonumber(maxDist) or math.huge
    for _, child in ipairs(workspace:GetChildren()) do
        local handle = child:FindFirstChild("Handle")
        if handle and string.find(child.Name, "Fruit") then
            local ok, pos = pcall(function()
                return handle.Position
            end)
            if ok and pos then
                local d = (pos - root.Position).Magnitude
                if d < bestDist then
                    best, bestDist = child, d
                end
            end
        end
    end
    return best, bestDist
end

function api.CollectBerries()
    -- fireproximityprompt est une fonction de l'executor : sans elle, rien n'est fait.
    if type(fireproximityprompt) ~= "function" then
        return 0
    end
    local count = 0
    for _, bush in ipairs(CollectionService:GetTagged("BerryBush")) do
        for _, child in ipairs(bush:GetChildren()) do
            local prompt = child:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                local ok = pcall(fireproximityprompt, prompt)
                if ok then
                    count = count + 1
                end
            end
        end
    end
    return count
end

function api.Status()
    return status, counters.chests, counters.berries, counters.fruits, counters.attacks
end

function api.ResetCounters()
    counters.chests = 0
    counters.berries = 0
    counters.fruits = 0
    counters.attacks = 0
    status = "Prêt."
end

function api.Tick(dt)
    local flags = BF.Flags.collect
    if not flags then
        return
    end
    acc = acc + (dt or 0)
    if acc < 0.25 then
        return
    end
    acc = 0
    local radius = tonumber(flags.radius) or 1000
    local root = getRoot()

    if flags.chests and root then
        local chest, d = api.FindChest(radius)
        if chest then
            pcall(function()
                root.CFrame = chest:GetPivot()
            end)
            counters.chests = counters.chests + 1
            status = "Coffre à " .. tostring(math.floor(d or 0)) .. " studs."
        end
    end

    if flags.fruits and root then
        local fruit, d = api.FindFruit(radius)
        if fruit and fruit.Handle then
            local handle = fruit.Handle
            pcall(function()
                root.CFrame = handle.CFrame
            end)
            counters.fruits = counters.fruits + 1
            status = "Fruit « " .. tostring(fruit.Name) .. " » à " .. tostring(math.floor(d or 0)) .. " studs."
        end
    end

    if flags.berries then
        local n = api.CollectBerries()
        if n > 0 then
            counters.berries = counters.berries + n
            status = tostring(n) .. " baie(s) ramassée(s)."
        end
    end

    if flags.attack then
        local char = LocalPlayer.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then
            pcall(function()
                tool:Activate()
            end)
            counters.attacks = counters.attacks + 1
            status = "Auto-attaque : " .. tostring(tool.Name)
        end
    end
end

function api.Init()
    BF.Bind(RunService.Heartbeat, api.Tick)
end

function api.Restore()
    if BF.Flags and BF.Flags.collect then
        BF.Flags.collect.chests = false
        BF.Flags.collect.berries = false
        BF.Flags.collect.fruits = false
        BF.Flags.collect.attack = false
    end
end

BF.Features.Register("Collect", api)


-- ===== 40_pages.lua =====
-- Blox Fruits Menu - 40_pages.lua
-- Construction des 8 pages : tableau de bord, combat, visuels, mouvement, teleportation, blox fruits, raids & donjons, parametres.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local UI = BF.UI
local T = BF.Theme
local FONT = Enum.Font.Gotham

BF.Pages = {}
local Pages = BF.Pages

local function saveFlag(tbl, key, value)
    tbl[key] = value
    BF.Save()
end

function Pages.Build()
    UI.Window.Tabs = {}
    UI.Window.Pages = {}

    UI.Tab("dashboard", "Accueil", "⌂")
    UI.Tab("combat", "Combat", "✛")
    UI.Tab("visuals", "Visuels", "◉")
    UI.Tab("movement", "Mouvement", "➤")
    UI.Tab("teleport", "Téléportation", "⌖")
    UI.Tab("bloxfruits", "Blox Fruits", "❖")
    UI.Tab("raid", "Raids & Donjons", "⚔")
    UI.Tab("farm", "Farm & collecte", "☘")
    UI.Tab("settings", "Paramètres", "⚙")

    -- ===================== ACCUEIL =====================
    do
        local page = UI.Page(
            "dashboard",
            "Accueil",
            "Vue d'ensemble : profil, session, mesures réelles et fonctionnalités actives",
            function(host)
                UI.Badge(host, "Luau · client-side", T.Accent)
            end
        )

        -- Carte héro (profil, niveau réel, session, vie et énergie).
        local hero = UI.HeroCard(page)

        -- Quatre tuiles de mesures réelles (FPS, ping, joueurs, mémoire).
        local tFps, tPing, tMem, tPlayers = UI.Tiles(page, 4, {
            { glyph = "◔", color = T.Ok },
            { glyph = "≈", color = T.Accent },
            { glyph = "♟", color = T.Accent },
            { glyph = "▣", color = T.Warn },
        })

        -- Fonctionnalités actives avec chrono (comme un hub).
        local features = UI.ActiveFeaturesCard(page)

        local function refreshDashboard()
            local okHero, errHero = pcall(hero.Refresh)
            if not okHero then
                BF.Log("Accueil (profil) : " .. tostring(errHero))
            end
            local okFeat, errFeat = pcall(features.Refresh)
            if not okFeat then
                BF.Log("Accueil (fonctionnalités) : " .. tostring(errFeat))
            end

            local fps = BF.Perf.fps
            local ping = BF.Ping()
            local mem = BF.MemoryMb()
            local count = #Players:GetPlayers()
            local maxPlayers = 0
            pcall(function()
                maxPlayers = tonumber(Players.MaxPlayers) or 0
            end)

            local fpsText = tostring(math.floor(fps + 0.5)) .. " FPS"
            tFps:Set(
                "FPS",
                fpsText,
                "images par seconde réelles",
                math.clamp(fps / 120, 0, 1),
                math.clamp(fps / 120, 0, 1)
            )
            if ping > 0 then
                tPing:Set(
                    "Ping",
                    tostring(math.floor(ping + 0.5)) .. " ms",
                    "vers le serveur Roblox",
                    math.clamp(1 - ping / 400, 0, 1),
                    math.clamp(1 - ping / 400, 0, 1)
                )
            else
                tPing:Set("Ping", "N/D", "statistique indisponible", 0, 0)
            end
            tMem:Set(
                "Mémoire",
                tostring(math.floor(mem + 0.5)) .. " Mo",
                UI.FormatClock(BF.SessionElapsed()),
                math.clamp(mem / 4000, 0, 1),
                math.clamp(mem / 4000, 0, 1)
            )
            local uid = "UID —"
            local okUid, uidVal = pcall(function()
                return LocalPlayer.UserId
            end)
            if okUid and uidVal ~= nil then
                uid = "UID " .. tostring(uidVal)
            end
            local playersText = tostring(count)
            if maxPlayers > 0 then
                playersText = playersText .. " / " .. tostring(maxPlayers)
            end
            local fill = maxPlayers > 0 and math.clamp(count / maxPlayers, 0, 1) or 0
            tPlayers:Set("Joueurs", playersText, uid, fill, fill)
        end
        refreshDashboard()

        local acc = 0
        BF.Bind(RunService.Heartbeat, function(dt)
            acc = acc + dt
            if acc < 0.5 then
                return
            end
            acc = 0
            refreshDashboard()
        end)

        local info = UI.Card(page, "État du système", "Ce que le menu fait — et ce qu'il ne fait pas", "ℹ")
        local c1, c2 = UI.Row(info, { 1, 1 })
        UI.Note(
            c1,
            "Toutes les actions sont côté client : rien n'est injecté dans le jeu, aucun fichier ni remote n'est modifié sans ton action.",
            "✓"
        )
        UI.Note(
            c1,
            "Aimbot, ESP, vitesse et vol restent locaux : le serveur peut les corriger (rubber-banding) selon son anti-triche.",
            "!"
        )
        UI.Note(
            c2,
            "Les remotes Blox Fruits (quêtes, fruits, achats) ne sont pas inventés : utilise l'explorateur de la page Blox Fruits.",
            "◆"
        )
        UI.Note(
            c2,
            "Aucune donnée n'est envoyée sur Internet. La configuration reste dans BloxFruitsMenu.json via ton executor.",
            "●"
        )

        local session = UI.Card(page, "Session", "Informations réelles sur le client", "▣")
        UI.KeyValue(session, "Compte", LocalPlayer.Name .. " (@" .. tostring(LocalPlayer.DisplayName) .. ")")
        UI.KeyValue(session, "PlaceId", tostring(game.PlaceId))
        local raceValue = LocalPlayer:FindFirstChild("Data") and LocalPlayer.Data:FindFirstChild("Race")
        UI.KeyValue(session, "Race", raceValue and tostring(raceValue.Value) or "N/D")
        UI.KeyValue(session, "Équipe", LocalPlayer.Team and tostring(LocalPlayer.Team.Name) or "Non choisie")
        UI.KeyValue(session, "Executor", BF.ExecutorName())
        UI.KeyValue(
            session,
            "Drawing API",
            type(Drawing) == "table" and "disponible" or "indisponible",
            type(Drawing) == "table" and T.Ok or T.Warn
        )
        UI.KeyValue(session, "Version du menu", BF.Version)

        local quick = UI.Card(page, "Accès rapide", "Navigue directement vers les modules principaux", "➤")
        local qr = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, quick)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, qr)
        UI.Button(qr, "Combat", "primary", function()
            UI.Show("combat")
        end, 130)
        UI.Button(qr, "Visuels", "ghost", function()
            UI.Show("visuals")
        end, 130)
        UI.Button(qr, "Mouvement", "ghost", function()
            UI.Show("movement")
        end, 130)
        UI.Button(qr, "Blox Fruits", "ghost", function()
            UI.Show("bloxfruits")
        end, 130)
    end

    -- ===================== COMBAT =====================
    do
        local page = UI.Page(
            "combat",
            "Combat",
            "Aimbot caméra et auto-click — uniquement des API client autorisées",
            function(host)
                UI.Badge(host, "Sans remote · sans hook", T.Accent)
            end
        )

        local aim = UI.Card(
            page,
            "Aimbot caméra",
            "Oriente la caméra vers la cible la plus proche dans le FOV. Aucun remote ni CFrame n'est envoyé au serveur.",
            "✛"
        )
        UI.Toggle(aim, "Activer l'aimbot", BF.Flags.aimbot.enabled, function(v)
            saveFlag(BF.Flags.aimbot, "enabled", v)
        end)

        local a1, a2 = UI.Row(aim, { 1, 1 })
        UI.Slider(a1, "FOV (rayon en pixels)", 40, 500, BF.Flags.aimbot.fov, 10, function(v)
            saveFlag(BF.Flags.aimbot, "fov", v)
        end)
        UI.Slider(a1, "Lissage (0 = instantané)", 0, 0.95, BF.Flags.aimbot.smooth, 0.05, function(v)
            saveFlag(BF.Flags.aimbot, "smooth", v)
        end)
        UI.Dropdown(a2, "Partie ciblée", { "Head", "HumanoidRootPart" }, BF.Flags.aimbot.part, function(v)
            saveFlag(BF.Flags.aimbot, "part", v)
        end)
        UI.Dropdown(a2, "Cibles", { "Joueurs et PNJ", "Joueurs", "PNJ" }, BF.Flags.aimbot.targets, function(v)
            saveFlag(BF.Flags.aimbot, "targets", v)
        end)

        UI.Toggle(aim, "Vérifier la ligne de vue (raycast)", BF.Flags.aimbot.visibleOnly, function(v)
            saveFlag(BF.Flags.aimbot, "visibleOnly", v)
        end)
        UI.Keybind(aim, "Touche à maintenir (clic droit = aucune)", BF.Flags.aimbot.key, function(v)
            saveFlag(BF.Flags.aimbot, "key", v)
        end)
        UI.Note(
            aim,
            "Le cercle du FOV s'affiche autour du centre de l'écran quand l'aimbot est activé. Le lissage élevé ralentit la visée ; 0 = verrouillage immédiat.",
            "●"
        )

        local click = UI.Card(
            page,
            "Auto-click",
            "Active l'outil équipé via tool:Activate() à la cadence choisie — utile pour les attaques de mêlée.",
            "✦"
        )
        UI.Toggle(click, "Activer l'auto-click", BF.Flags.aimbot.autoClick, function(v)
            saveFlag(BF.Flags.aimbot, "autoClick", v)
        end)
        UI.Slider(click, "Clics par seconde", 1, 20, BF.Flags.aimbot.cps, 1, function(v)
            saveFlag(BF.Flags.aimbot, "cps", v)
        end)
        UI.Note(
            click,
            "L'auto-click n'envoie aucun remote : il appelle seulement l'action de l'outil déjà équipé. Un anti-triche serveur peut limiter la cadence.",
            "!"
        )
    end

    -- ===================== VISUELS =====================
    do
        local page = UI.Page(
            "visuals",
            "Visuels",
            "ESP joueurs et objets via Drawing API — aucune modification du jeu",
            function(host)
                UI.Badge(
                    host,
                    type(Drawing) == "table" and "Drawing prêt" or "Drawing absent",
                    type(Drawing) == "table" and T.Ok or T.Warn
                )
            end
        )

        local esp = UI.Card(
            page,
            "ESP joueurs",
            "Boîtes, noms, vie, distance et tracés pour les autres joueurs du serveur",
            "◉"
        )
        UI.Toggle(esp, "Activer l'ESP joueurs", BF.Flags.esp.enabled, function(v)
            saveFlag(BF.Flags.esp, "enabled", v)
        end)

        local e1, e2 = UI.Row(esp, { 1, 1 })
        UI.Toggle(e1, "Boîtes", BF.Flags.esp.boxes, function(v)
            saveFlag(BF.Flags.esp, "boxes", v)
        end)
        UI.Toggle(e1, "Noms", BF.Flags.esp.names, function(v)
            saveFlag(BF.Flags.esp, "names", v)
        end)
        UI.Toggle(e1, "Barre de vie", BF.Flags.esp.health, function(v)
            saveFlag(BF.Flags.esp, "health", v)
        end)
        UI.Toggle(e2, "Distance", BF.Flags.esp.distance, function(v)
            saveFlag(BF.Flags.esp, "distance", v)
        end)
        UI.Toggle(e2, "Tracés", BF.Flags.esp.tracers, function(v)
            saveFlag(BF.Flags.esp, "tracers", v)
        end)
        UI.Slider(esp, "Distance maximale (studs)", 100, 5000, BF.Flags.esp.maxDistance, 100, function(v)
            saveFlag(BF.Flags.esp, "maxDistance", v)
        end)

        local obj = UI.Card(
            page,
            "ESP objets",
            "Détecte les objets du workspace dont le nom contient un des mots-clés",
            "◇"
        )
        UI.Toggle(obj, "Activer l'ESP objets", BF.Flags.esp.objects, function(v)
            saveFlag(BF.Flags.esp, "objects", v)
        end)
        UI.TextBox(
            obj,
            "Mots-clés (séparés par des virgules)",
            "ex : Fruit, Chest",
            BF.Flags.esp.keywords,
            function(v)
                saveFlag(BF.Flags.esp, "keywords", v)
            end
        )
        UI.Note(
            obj,
            "Les noms exacts des fruits et coffres varient selon le build. Les mots-clés par défaut sont « Fruit, Chest » : observe les objets en jeu puis ajuste la liste.",
            "●"
        )

        local info = UI.Card(page, "Limites de l'ESP", nil, "ℹ")
        UI.Note(
            info,
            "L'ESP nécessite une API Drawing fournie par l'executor. Sans elle, la page reste fonctionnelle mais rien ne s'affiche et un avertissement apparaît au chargement.",
            "!"
        )
    end

    -- ===================== MOUVEMENT =====================
    do
        local page = UI.Page(
            "movement",
            "Mouvement",
            "Vitesse, saut, vol et noclip côté client — le serveur peut corriger ces valeurs",
            function(host)
                UI.Badge(host, "Client-side", T.Accent)
            end
        )

        local speedCard = UI.Card(
            page,
            "Vitesse et saut",
            "Modifie les propriétés du Humanoid local ; 16 et 50 correspondent aux valeurs par défaut et ne sont pas forcées.",
            "➤"
        )
        UI.Slider(speedCard, "WalkSpeed", 16, 200, BF.Flags.movement.speed, 1, function(v)
            saveFlag(BF.Flags.movement, "speed", v)
        end)
        UI.Slider(speedCard, "JumpPower", 50, 300, BF.Flags.movement.jump, 5, function(v)
            saveFlag(BF.Flags.movement, "jump", v)
        end)
        UI.Toggle(speedCard, "Saut infini (client)", BF.Flags.movement.infJump, function(v)
            saveFlag(BF.Flags.movement, "infJump", v)
        end)

        local flyCard = UI.Card(
            page,
            "Vol et noclip",
            "Vol caméra-relative avec W/A/S/D, Espace pour monter, Ctrl gauche pour descendre.",
            "✈"
        )
        UI.Toggle(flyCard, "Activer le vol", BF.Flags.movement.fly, function(v)
            saveFlag(BF.Flags.movement, "fly", v)
        end)
        UI.Slider(flyCard, "Vitesse de vol", 20, 300, BF.Flags.movement.flySpeed, 5, function(v)
            saveFlag(BF.Flags.movement, "flySpeed", v)
        end)
        UI.Toggle(flyCard, "Noclip (traverse les murs)", BF.Flags.movement.noclip, function(v)
            saveFlag(BF.Flags.movement, "noclip", v)
        end)

        local resetRow = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, flyCard)
        UI.Button(resetRow, "Réinitialiser les mouvements", "ghost", function()
            BF.Flags.movement.speed = 16
            BF.Flags.movement.jump = 50
            BF.Flags.movement.fly = false
            BF.Flags.movement.noclip = false
            BF.Flags.movement.infJump = false
            BF.Save()
            BF.Notify(
                "Valeurs de mouvement réinitialisées dans la configuration. Recharge la page ou le script pour voir les curseurs à jour.",
                "ok"
            )
        end, 270)

        UI.Note(
            page,
            "Ces fonctions restent locales : en jeu, le serveur peut réappliquer sa propre vitesse ou repositionner ton personnage. Aucun contournement d'anti-triche n'est implémenté.",
            "!"
        )
    end

    -- ===================== TÉLÉPORTATION =====================
    do
        local page = UI.Page(
            "teleport",
            "Téléportation",
            "Déplace ton personnage local vers un joueur, des coordonnées ou une position enregistrée",
            function(host)
                UI.Badge(host, "Client-side", T.Accent)
            end
        )

        local refreshPlayers
        local refreshSaved
        local playerDD, savedDD, xBox, yBox, zBox

        local pcard = UI.Card(page, "Vers un joueur", "Choisis un autre joueur du serveur puis valide", "⌖")
        playerDD = UI.Dropdown(pcard, "Joueur", {}, nil, nil)
        local prow = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, pcard)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
        }, prow)
        UI.Button(prow, "Téléporter", "primary", function()
            local name = playerDD.Get()
            local target = name and Players:FindFirstChild(name)
            local ok, msg = BF.Features.Teleport.ToPlayer(target)
            BF.Notify(msg, ok and "ok" or "error")
        end, 150)
        UI.Button(prow, "Rafraîchir la liste", "ghost", function()
            refreshPlayers()
        end, 170)

        local ccard = UI.Card(
            page,
            "Vers des coordonnées",
            "Entre trois nombres puis valide ; la rotation actuelle est conservée",
            "◎"
        )
        xBox = UI.TextBox(ccard, "X", "0", "", nil)
        yBox = UI.TextBox(ccard, "Y", "0", "", nil)
        zBox = UI.TextBox(ccard, "Z", "0", "", nil)
        local cbtn = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, ccard)
        UI.Button(cbtn, "Téléporter aux coordonnées", "primary", function()
            local ok, msg = BF.Features.Teleport.To(tonumber(xBox.Get()), tonumber(yBox.Get()), tonumber(zBox.Get()))
            BF.Notify(msg, ok and "ok" or "error")
        end, 250)

        local ecard = UI.Card(
            page,
            "Entrées spéciales (requestEntrance)",
            "Demande au serveur l'accès à une zone de la mer courante (coordonnées du script de référence). Le serveur reste seul juge.",
            "⇱"
        )
        local ehost = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, ecard)
        UI.New("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, ehost)
        local refreshEntrances
        refreshEntrances = function()
            for _, c in ipairs(ehost:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end
            local info = BF.Features.ServerInfo
            local list = info.Entrances()
            UI.Label(
                ehost,
                "Mer détectée : " .. tostring(info.Sea() or ("inconnue (PlaceId " .. tostring(game.PlaceId) .. ")")),
                11,
                T.Sub,
                FONT,
                {
                    Size = UDim2.new(1, 0, 0, 18),
                }
            )
            if #list == 0 then
                UI.Label(ehost, "Aucune entrée connue pour cette mer.", 11.5, T.Muted, FONT, {
                    Size = UDim2.new(1, 0, 0, 20),
                })
                return
            end
            for _, entry in ipairs(list) do
                UI.Button(ehost, entry.label, "ghost", function()
                    local ok, msg = info.RequestEntrance(entry.label)
                    BF.Notify(msg, ok and "ok" or "error")
                end, 260)
            end
        end

        local scard =
            UI.Card(page, "Positions enregistrées", "Sauvegarde la position actuelle dans la configuration", "▣")
        local nameBox = UI.TextBox(scard, "Nom", "Position 1", "", nil)
        local saveHolder = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, scard)
        UI.Button(saveHolder, "Enregistrer la position", "ghost", function()
            local ok, res = BF.Features.Teleport.Save(nameBox.Get())
            if ok then
                nameBox.Set("")
                refreshSaved()
                savedDD.Set(res, true)
                BF.Notify("Position enregistrée : " .. tostring(res), "ok")
            else
                BF.Notify(tostring(res), "error")
            end
        end, 180)

        savedDD = UI.Dropdown(scard, "Position", {}, nil, nil)
        local sbtns = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, scard)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
        }, sbtns)
        UI.Button(sbtns, "Téléporter", "primary", function()
            local name = savedDD.Get()
            if not name then
                BF.Notify("Aucune position enregistrée.", "info")
                return
            end
            local ok, msg = BF.Features.Teleport.ToSaved(name)
            BF.Notify(msg, ok and "ok" or "error")
        end, 140)
        UI.Button(sbtns, "Supprimer", "danger", function()
            local name = savedDD.Get()
            if not name then
                return
            end
            local ok, msg = BF.Features.Teleport.Delete(name)
            if ok then
                refreshSaved()
                BF.Notify("Position supprimée : " .. tostring(msg), "ok")
            else
                BF.Notify(tostring(msg), "error")
            end
        end, 120)
        UI.Button(sbtns, "Rafraîchir", "ghost", function()
            refreshSaved()
        end, 120)

        refreshPlayers = function()
            local names = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    table.insert(names, p.Name)
                end
            end
            table.sort(names)
            playerDD.SetOptions(names, true)
        end

        refreshSaved = function()
            savedDD.SetOptions(BF.Features.Teleport.List(), true)
        end

        page.OnShow = function()
            refreshPlayers()
            refreshSaved()
            refreshEntrances()
            local pos = BF.Features.Teleport.Position()
            if pos then
                xBox.Set(math.floor(pos.X * 10) / 10)
                yBox.Set(math.floor(pos.Y * 10) / 10)
                zBox.Set(math.floor(pos.Z * 10) / 10)
            end
        end

        UI.Note(
            page,
            "La téléportation réapplique la position cible pendant ~0,6 s pour contrer un retour serveur. Si le serveur refuse le déplacement (zone protégée ou anti-triche), le personnage revient à sa position précédente.",
            "!"
        )
    end

    -- ===================== BLOX FRUITS =====================
    do
        local page = UI.Page(
            "bloxfruits",
            "Blox Fruits",
            "Outils réels pour explorer les remotes du build courant — aucun nom d'action inventé",
            function(host)
                UI.Badge(host, "Découverte · test · boucle", T.Accent3)
            end
        )

        local BFapi = BF.Features.BloxFruits
        local refreshRemotes
        local testerDD, testerArgs, resultLabel, loopToggle
        local buttonsHolder

        -- ===== Événements du serveur (chemins réels du build) =====
        local info = BF.Features.ServerInfo
        local eCard = UI.Card(
            page,
            "Événements du serveur",
            "Détection en direct d'après les chemins du build actuel — bouton TP direct si l'événement est présent.",
            "◎"
        )
        local locRows = {}
        for _, loc in ipairs(info.Locations) do
            local row = UI.New("Frame", {
                Size = UDim2.new(1, 0, 0, 38),
                BackgroundColor3 = T.Card2,
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
            }, eCard)
            UI.Corner(row, 7)
            local dot = UI.New("Frame", {
                Size = UDim2.fromOffset(8, 8),
                Position = UDim2.new(0, 10, 0.5, -4),
                BackgroundColor3 = T.Muted,
                BorderSizePixel = 0,
            }, row)
            UI.Corner(dot, 4)
            UI.Label(row, loc.label, 12, T.Text, Enum.Font.GothamMedium, {
                Position = UDim2.fromOffset(26, 0),
                Size = UDim2.new(1, -170, 1, 0),
            })
            local status = UI.Label(row, "…", 11, T.Muted, FONT, {
                Position = UDim2.new(1, -158, 0, 0),
                Size = UDim2.fromOffset(80, 38),
                TextXAlignment = Enum.TextXAlignment.Right,
            })
            local tpBtn = UI.Button(row, "TP", "ghost", function()
                local part = info.FindPart(loc)
                if not part then
                    BF.Notify(loc.label .. " introuvable sur ce serveur.", "info")
                    return
                end
                local ok, msg = BF.Features.Teleport.ToPart(part)
                BF.Notify(msg, ok and "ok" or "error")
            end, 64)
            tpBtn.Position = UDim2.new(1, -70, 0.5, -17)
            locRows[loc.id] = { dot = dot, status = status }
        end

        local function statRow(label)
            local _, v = UI.KeyValue(eCard, label, "…")
            return v
        end
        local moonV = statRow("Phase de lune")
        local timeV = statRow("Heure in-game")
        local bossV = statRow("Boss (Rip Indra · Dough King · Tyrant)")
        local eliteV = statRow("Elite Hunter (Diablo · Deandre · Urban)")
        local cpV = statRow("Cake Prince")
        local bonesV = statRow("Os (Bones Check)")
        local cdkV = statRow("CDK (progression de quête)")

        local refreshEvents
        do
            local cache = { cp = "…", elite = "…", bones = "…", cdk = "…" }
            refreshEvents = function()
                local snap = info.Snapshot()
                for _, loc in ipairs(info.Locations) do
                    local r = locRows[loc.id]
                    local present = snap.locations[loc.id] == true
                    r.status.Text = present and "Présent" or "Absent"
                    r.status.TextColor3 = present and T.Ok or T.Muted
                    r.dot.BackgroundColor3 = present and T.Ok or T.Muted
                end
                moonV.Text = snap.moon
                moonV.TextColor3 = snap.moonScore >= 5 and T.Ok or T.Sub
                timeV.Text = snap.time
                local b = snap.bosses
                local function mark(flag)
                    return flag and "OK" or "—"
                end
                bossV.Text = string.format(
                    "Rip Indra: %s  ·  Dough King: %s  ·  Tyrant: %s",
                    mark(b.ripIndra),
                    mark(b.doughKing),
                    mark(b.tyrant)
                )
                bossV.TextColor3 = (b.ripIndra or b.doughKing or b.tyrant) and T.Ok or T.Sub
                eliteV.Text = (b.elite and "Présent" or "Absent") .. "  ·  Progression : " .. tostring(cache.elite)
                eliteV.TextColor3 = b.elite and T.Ok or T.Sub
                cpV.Text = tostring(cache.cp)
                bonesV.Text = tostring(cache.bones)
                cdkV.Text = tostring(cache.cdk)
            end
            task.spawn(function()
                while true do
                    task.wait(2.5)
                    if BF.Loaded then
                        local ok, res = info.CakePrince()
                        cache.cp = ok and tostring(res) or ("Erreur : " .. tostring(res))
                        local ok2, res2 = info.EliteProgress()
                        cache.elite = ok2 and tostring(res2) or "N/D"
                        local ok3, res3 = info.BonesCheck()
                        cache.bones = ok3 and tostring(res3) or "N/D"
                        if BF.Features.Actions then
                            local cdk, cdkErr = BF.Features.Actions.CDKProgress()
                            cache.cdk = cdk and tostring(cdk) or ("Erreur : " .. tostring(cdkErr))
                        end
                    end
                end
            end)
        end
        refreshEvents()

        -- ===== Auto farm PNJ =====
        local Farm = BF.Features.Farm
        local fCard = UI.Card(
            page,
            "Auto Farm PNJ & Boss",
            "Cible le PNJ le plus proche dans workspace.Enemies, se téléporte près de lui et attaque avec l'outil équipé (ou équipé depuis le sac).",
            "⚔"
        )
        local mobDD
        local function mobOptions()
            local list = { "Auto" }
            for _, n in ipairs(Farm.MobList()) do
                table.insert(list, n)
            end
            return list
        end
        mobDD = UI.Dropdown(fCard, "PNJ ciblé (mer courante)", mobOptions(), BF.Flags.farm.mob or "Auto", function(v)
            saveFlag(BF.Flags.farm, "mob", v)
        end)
        local farmToggle
        farmToggle = UI.Toggle(fCard, "Activer l'auto farm PNJ", BF.Flags.farm.autoMob, function(v)
            BF.Flags.farm.autoMob = v
            if v then
                BF.Flags.farm.autoBoss = false
                BF.Flags.farm.mob = mobDD.Get()
                Farm.Reset()
            end
            BF.Save()
        end)
        local bossDD
        local function bossOptions()
            local list = { "Auto" }
            for _, n in ipairs(Farm.BossList()) do
                table.insert(list, n)
            end
            return list
        end
        bossDD = UI.Dropdown(
            fCard,
            "Boss ciblé (mer courante)",
            bossOptions(),
            BF.Flags.farm.boss or "Auto",
            function(v)
                saveFlag(BF.Flags.farm, "boss", v)
            end
        )
        local bossToggle
        bossToggle = UI.Toggle(fCard, "Activer l'auto farm Boss", BF.Flags.farm.autoBoss, function(v)
            BF.Flags.farm.autoBoss = v
            if v then
                BF.Flags.farm.autoMob = false
                BF.Flags.farm.boss = bossDD.Get()
                Farm.Reset()
            end
            BF.Save()
        end)
        UI.Toggle(
            fCard,
            "Attaquer avec l'outil équipé (tool:Activate)",
            BF.Flags.farm.autoAttack ~= false,
            function(v)
                saveFlag(BF.Flags.farm, "autoAttack", v)
            end
        )
        UI.Toggle(fCard, "Équiper automatiquement une arme du sac", BF.Flags.farm.autoEquip ~= false, function(v)
            saveFlag(BF.Flags.farm, "autoEquip", v)
        end)
        UI.Toggle(fCard, "Se téléporter près de la cible", BF.Flags.farm.tpToTarget ~= false, function(v)
            saveFlag(BF.Flags.farm, "tpToTarget", v)
        end)
        local farmStatus = UI.Label(fCard, "Statut : arrêté", 11.5, T.Sub, FONT, {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
        })
        local seaName = info.Sea()
        UI.Label(
            fCard,
            "Mer : "
                .. tostring(seaName or "inconnue")
                .. " · "
                .. tostring(#Farm.MobList())
                .. " PNJ et "
                .. tostring(#Farm.BossList())
                .. " boss dans les listes",
            10.5,
            T.Muted,
            FONT,
            {
                Size = UDim2.new(1, 0, 0, 16),
            }
        )
        UI.Note(
            fCard,
            "Le serveur peut refuser ou corriger les dégâts et positions (anti-triche). Les boss et événements ont leurs propres règles.",
            "!"
        )

        -- ===== Actions serveur (commandes réelles des scripts de référence) =====
        local Actions = BF.Features.Actions
        local aCard = UI.Card(
            page,
            "Actions serveur",
            "Commandes réelles présentes dans les scripts de référence. Le serveur reste seul juge du résultat.",
            "⚡"
        )
        local function actionButton(parent, label, kind, width, fn)
            UI.Button(parent, label, kind, function()
                task.spawn(function()
                    local ok, a, b = pcall(fn)
                    if not ok then
                        BF.Notify("Erreur : " .. tostring(a), "error")
                        return
                    end
                    BF.Notify(tostring(b), a and "ok" or "error")
                end)
            end, width)
        end
        local function buttonRow(parent)
            local row = UI.New("Frame", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
            }, parent)
            UI.New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, row)
            return row
        end

        local spawnRow = buttonRow(aCard)
        actionButton(spawnRow, "Définir le point de spawn (SetSpawnPoint)", "primary", 330, function()
            return Actions.SetSpawnPoint()
        end)

        local boatDD = UI.Dropdown(aCard, "Bateau", Actions.Boats, Actions.Boats[1], nil)
        local boatRow = buttonRow(aCard)
        actionButton(boatRow, "Acheter le bateau (BuyBoat)", "ghost", 260, function()
            return Actions.BuyBoat(boatDD.Get())
        end)

        local craftDD = UI.Dropdown(aCard, "Objet à crafter", Actions.CraftItems, Actions.CraftItems[1], nil)
        local craftRow = buttonRow(aCard)
        actionButton(craftRow, "Crafter l'objet (CraftItem)", "ghost", 260, function()
            return Actions.CraftItem(craftDD.Get())
        end)

        local baitDD = UI.Dropdown(aCard, "Appât", Actions.Baits, Actions.Baits[1], nil)
        local baitRow = buttonRow(aCard)
        actionButton(baitRow, "Fabriquer l'appât (RF/Craft)", "ghost", 260, function()
            return Actions.CraftBait(baitDD.Get())
        end)

        local fishRow = buttonRow(aCard)
        actionButton(fishRow, "Vendre les poissons", "ghost", 170, function()
            return Actions.SellFish()
        end)
        actionButton(fishRow, "Valider quête de pêche", "ghost", 180, function()
            return Actions.FinishFishingQuest()
        end)

        local kitRow = buttonRow(aCard)
        actionButton(kitRow, "Prier la statue Kitsune", "ghost", 170, function()
            return Actions.PrayKitsuneStatue()
        end)
        actionButton(kitRow, "Toucher la statue Kitsune", "ghost", 180, function()
            return Actions.TouchKitsuneStatue()
        end)
        UI.Note(
            aCard,
            "Les listes de bateaux, objets et appâts viennent des scripts de référence. Si un nom n'existe plus sur le build, le serveur renvoie une erreur affichée en notification.",
            "●"
        )

        -- ===== Voyage, équipe & achats (commandes réelles du script de référence) =====
        local ServerInfo = BF.Features.ServerInfo
        local travelCard = UI.Card(
            page,
            "Voyage, équipe & achats",
            "Commandes réelles du serveur (CommF_) : changement de mer, équipe et dealers. Le serveur reste seul juge du résultat.",
            "⛵"
        )
        local travelRow = buttonRow(travelCard)
        actionButton(travelRow, "Sea 2 · Dressrosa", "ghost", 170, function()
            return ServerInfo.Travel(2)
        end)
        actionButton(travelRow, "Sea 3 · Zou", "ghost", 150, function()
            return ServerInfo.Travel(3)
        end)
        local teamRow = buttonRow(travelCard)
        actionButton(teamRow, "Équipe Pirates", "ghost", 150, function()
            return ServerInfo.SetTeam("Pirates")
        end)
        actionButton(teamRow, "Équipe Marines", "ghost", 150, function()
            return ServerInfo.SetTeam("Marines")
        end)

        local function confirmedBuy(title, desc, fn)
            UI.Confirm(title, desc, function()
                task.spawn(function()
                    local ok, a, b = pcall(fn)
                    if not ok then
                        BF.Notify("Erreur : " .. tostring(a), "error")
                        return
                    end
                    BF.Notify(tostring(b), a and "ok" or "error")
                end)
            end)
        end
        local dealerRow = buttonRow(travelCard)
        UI.Button(dealerRow, "Épée légendaire (2 M Beli)", "ghost", function()
            confirmedBuy(
                "Acheter l'épée légendaire ?",
                "LegendarySwordDealer coûte 2 000 000 Beli. Le serveur vérifie les fonds et les conditions.",
                function()
                    return ServerInfo.BuyLegendarySword()
                end
            )
        end, 220)
        UI.Button(dealerRow, "Couleur de haki (7 500 Fragments)", "ghost", function()
            confirmedBuy(
                "Acheter une couleur de haki ?",
                "ColorsDealer coûte 7 500 Fragments. Le serveur vérifie les fonds et les conditions.",
                function()
                    return ServerInfo.BuyHakiColor()
                end
            )
        end, 240)

        -- ===== Progression : points de stats, boutique, race et codes =====
        local progCard = UI.Card(
            page,
            "Progression & boutique",
            "Points de stats (Data.Points), achats CommF_, race et codes promotionnels. Le serveur reste seul juge du résultat.",
            "✦"
        )
        local statNames = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }
        local statDD = UI.Dropdown(progCard, "Statistique", statNames, statNames[1], nil)
        local amountLabels = { "1", "5", "10", "25", "50", "100" }
        local amountDD = UI.Dropdown(progCard, "Points à ajouter", amountLabels, "10", nil)
        local statRow = buttonRow(progCard)
        actionButton(statRow, "Ajouter les points", "primary", 170, function()
            return ServerInfo.AddPoints(statDD.Get(), tonumber(amountDD.Get()))
        end)
        actionButton(statRow, "Rembourser les stats", "ghost", 180, function()
            return ServerInfo.ShopBuy("Rembourser les stats")
        end)

        local shopDD =
            UI.Dropdown(progCard, "Boutique (CommF_)", ServerInfo.ShopLabels(), ServerInfo.ShopLabels()[1], nil)
        local shopRow = buttonRow(progCard)
        UI.Button(shopRow, "Acheter", "ghost", function()
            local label = shopDD.Get()
            confirmedBuy(
                "Acheter « " .. tostring(label) .. " » ?",
                "Commande réelle envoyée au serveur : il vérifie les fonds et les conditions.",
                function()
                    return ServerInfo.ShopBuy(label)
                end
            )
        end, 140)

        local raceRow = buttonRow(progCard)
        actionButton(raceRow, "Améliorer la race", "ghost", 160, function()
            return ServerInfo.UpgradeRace()
        end)
        actionButton(raceRow, "Capacité de race (V3)", "ghost", 180, function()
            return ServerInfo.ActivateRaceAbility()
        end)
        actionButton(raceRow, "Race V4 : vérifier", "ghost", 170, function()
            return ServerInfo.RaceV4Check()
        end)

        local codeRow = buttonRow(progCard)
        UI.Button(codeRow, "Utiliser tous les codes", "ghost", function()
            UI.Confirm(
                "Utiliser les " .. tostring(#ServerInfo.Codes) .. " codes ?",
                "Chaque code est envoyé au serveur, qui répondra s'il est valide ou expiré.",
                function()
                    task.spawn(function()
                        local ok, a, b = pcall(ServerInfo.RedeemCodes)
                        if not ok then
                            BF.Notify("Erreur : " .. tostring(a), "error")
                            return
                        end
                        BF.Notify(tostring(b), "ok")
                    end)
                end
            )
        end, 200)

        local rcard = UI.Card(
            page,
            "Remotes du build actuel",
            "RemoteEvents et RemoteFunctions trouvés dans ReplicatedStorage. Clique sur une ligne pour copier son chemin.",
            "❖"
        )
        local rhead = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, rcard)
        UI.Button(rhead, "Analyser ReplicatedStorage", "primary", function()
            refreshRemotes()
        end, 210)
        local host = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, rcard)
        UI.New("UIListLayout", {
            Padding = UDim.new(0, 4),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, host)

        local tcard = UI.Card(
            page,
            "Testeur de remote",
            'Appelle un remote avec des arguments JSON (ex : ["Argument", 1, true]) ou séparés par des virgules',
            "✦"
        )
        testerDD = UI.Dropdown(tcard, "Remote", {}, nil, nil)
        testerArgs = UI.TextBox(tcard, "Arguments", "[]", BF.Flags.farm.args or "[]", function(v)
            saveFlag(BF.Flags.farm, "args", v)
        end)
        buttonsHolder = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, tcard)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
        }, buttonsHolder)

        resultLabel = UI.Label(tcard, "Aucun test lancé.", 11.5, T.Sub, FONT, {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
        })

        local function runTest(mode)
            local path = testerDD.Get()
            if not path then
                BF.Notify("Sélectionne d'abord un remote.", "info")
                return
            end
            local argsText = testerArgs.Get()
            resultLabel.Text = "Appel en cours…"
            resultLabel.TextColor3 = T.Sub
            task.spawn(function()
                local ok, res = BFapi.Test(path, argsText, mode)
                resultLabel.Text = (ok and "Succès : " or "Erreur : ") .. tostring(res)
                resultLabel.TextColor3 = ok and T.Ok or T.Danger
            end)
        end

        UI.Button(buttonsHolder, "InvokeServer", "primary", function()
            runTest("invoke")
        end, 150)
        UI.Button(buttonsHolder, "FireServer", "ghost", function()
            runTest("fire")
        end, 150)

        local lcard = UI.Card(
            page,
            "Boucle d'invocation (avancé)",
            "Répète l'appel d'un remote à intervalle régulier. À utiliser uniquement avec un remote et des arguments que tu as vérifiés.",
            "↻"
        )
        local loopPath = UI.TextBox(
            lcard,
            "Chemin du remote",
            "ex : ReplicatedStorage.Remotes.NomDuRemote",
            BF.Flags.farm.remotePath,
            function(v)
                saveFlag(BF.Flags.farm, "remotePath", v)
            end
        )
        local loopArgs = UI.TextBox(lcard, "Arguments (JSON)", "[]", BF.Flags.farm.args or "[]", function(v)
            saveFlag(BF.Flags.farm, "args", v)
        end)
        UI.Slider(lcard, "Intervalle (secondes)", 0.2, 10, BF.Flags.farm.interval or 1, 0.2, function(v)
            saveFlag(BF.Flags.farm, "interval", v)
        end)
        loopToggle = UI.Toggle(lcard, "Activer la boucle", false, function(v)
            if v then
                BF.Flags.farm.args = loopArgs.Get()
                BF.Flags.farm.remotePath = loopPath.Get()
                local ok, err = BFapi.Start()
                if not ok then
                    loopToggle.Set(false, true)
                    BF.Notify(tostring(err), "error")
                end
            else
                BFapi.Stop()
            end
        end)
        local loopStatus = UI.Label(lcard, "Statut : arrêtée", 11.5, T.Sub, FONT, {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
        })

        local fcard = UI.Card(
            page,
            "Fermes par remote : ce qui reste manuel",
            "Les quêtes automatiques complètes, achats de fruits, raids et événements dépendent de commandes qui n'étaient pas toutes dans les extraits fournis.",
            "!"
        )
        UI.Note(
            fcard,
            "Déjà intégré ci-dessus : auto farm PNJ et Boss (workspace.Enemies), actions serveur (spawn, bateaux, craft, pêche, statues Kitsune), événements + TP, entrées requestEntrance.",
            "✓"
        )
        UI.Note(
            fcard,
            "Pour le reste : ouvre l'explorateur de remotes, repère les commandes utiles, teste-les avec le testeur, puis utilise la boucle d'invocation avec les arguments confirmés.",
            "▸"
        )
        UI.Note(
            fcard,
            "Les commandes des extraits non fournis (quêtes de niveau, CDK complet, Godhuman, raids…) ne sont pas inventées : fournis les extraits correspondants pour les ajouter.",
            "●"
        )

        refreshRemotes = function(selectPath)
            local list = BFapi.ListRemotes()
            local paths = {}
            for _, item in ipairs(list) do
                table.insert(paths, item.path)
            end
            testerDD.SetOptions(paths, true)
            if selectPath then
                testerDD.Set(selectPath, true)
            end

            for _, c in ipairs(host:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end

            if #list == 0 then
                UI.Label(
                    host,
                    "Aucun remote trouvé (explorateur indisponible ou ReplicatedStorage vide).",
                    11.5,
                    T.Sub,
                    FONT,
                    {
                        Size = UDim2.new(1, 0, 0, 24),
                        TextWrapped = true,
                    }
                )
                return
            end

            for i = 1, math.min(#list, 40) do
                local item = list[i]
                local row = UI.New("Frame", {
                    Size = UDim2.new(1, 0, 0, 28),
                    BackgroundColor3 = T.Card2,
                    BackgroundTransparency = 0.45,
                    BorderSizePixel = 0,
                }, host)
                UI.Corner(row, 6)
                UI.Badge(
                    row,
                    item.class == "RemoteFunction" and "RF" or "RE",
                    item.class == "RemoteFunction" and T.Accent3 or T.Accent
                ).Position =
                    UDim2.fromOffset(6, 5)
                UI.Label(row, item.path, 11, T.Sub, FONT, {
                    Position = UDim2.fromOffset(44, 0),
                    Size = UDim2.new(1, -50, 1, 0),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local hit = UI.New("TextButton", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                }, row)
                hit.MouseButton1Click:Connect(function()
                    testerDD.Set(item.path, true)
                    local copied = BF.CopyToClipboard(item.path)
                    BF.Notify(copied and ("Copié : " .. item.path) or ("Sélectionné : " .. item.path), "info")
                end)
            end
            if #list > 40 then
                UI.Label(
                    host,
                    "… et " .. tostring(#list - 40) .. " autres remotes (non affichés).",
                    10.5,
                    T.Muted,
                    FONT,
                    {
                        Size = UDim2.new(1, 0, 0, 18),
                    }
                )
            end
        end

        page.OnShow = function()
            if #testerDD.options == 0 then
                refreshRemotes()
            end
        end

        local statusAcc = 0
        BF.Bind(RunService.Heartbeat, function(dt)
            statusAcc = statusAcc + dt
            if statusAcc < 0.5 then
                return
            end
            statusAcc = 0
            local txt = "Statut : " .. tostring(BFapi.status)
            if BFapi.lastError ~= "" then
                txt = txt .. " — dernière erreur : " .. tostring(BFapi.lastError)
            end
            loopStatus.Text = txt
            loopStatus.TextColor3 = BFapi.running and T.Ok or T.Sub
            if loopToggle.Get() ~= BFapi.running then
                loopToggle.Set(BFapi.running, true)
            end
            refreshEvents()
            local farming = BF.Flags.farm.autoMob == true or BF.Flags.farm.autoBoss == true
            local farmTxt = "Statut : " .. (farming and tostring(Farm.status) or "arrêté")
            if farming and Farm.lastError and Farm.lastError ~= "" then
                farmTxt = farmTxt .. " — erreur : " .. tostring(Farm.lastError)
            end
            farmStatus.Text = farmTxt
            farmStatus.TextColor3 = farming and (Farm.lastError ~= "" and T.Danger or T.Ok) or T.Sub
            if farmToggle.Get() ~= (BF.Flags.farm.autoMob == true) then
                farmToggle.Set(BF.Flags.farm.autoMob == true, true)
            end
            if bossToggle.Get() ~= (BF.Flags.farm.autoBoss == true) then
                bossToggle.Set(BF.Flags.farm.autoBoss == true, true)
            end
        end)
    end

    -- ===================== RAIDS & DONJONS =====================
    do
        local page = UI.Page(
            "raid",
            "Raids & Donjons",
            "Raids : chip, lancement, nettoyage et éveil · Donjons : statut, énergie et voyage — remotes réels du build",
            function(host)
                UI.Badge(host, "Remotes réels · LEAD signalé", T.Accent)
            end
        )

        local Raid = BF.Features.Raid
        local RState = Raid.State

        local function btnRow(parent)
            local row = UI.New("Frame", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
            }, parent)
            UI.New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, row)
            return row
        end

        local function actBtn(parent, label, kind, width, fn)
            UI.Button(parent, label, kind, function()
                task.spawn(function()
                    local ok, a, b = pcall(fn)
                    if not ok then
                        BF.Notify("Erreur : " .. tostring(a), "error")
                        return
                    end
                    BF.Notify(tostring(b), a and "ok" or "error")
                end)
            end, width)
        end

        local function wrappedLabel(parent, text, size, color)
            return UI.Label(parent, text, size or 11.5, color or T.Sub, FONT, {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
            })
        end

        -- ===== Statut raid en direct =====
        local sCard = UI.Card(
            page,
            "Statut du raid",
            "Lit l'attribut joueur IslandRaiding et les signaux Remotes.Raids (StartTimer / Finished).",
            "◎"
        )
        local raidLineLabel = wrappedLabel(sCard, Raid.RaidLine(), 11.5, T.Sub)
        local chipLineLabel =
            wrappedLabel(sCard, "Chip Special Microchip : aucun · Timer serveur : inactif", 11, T.Muted)

        -- ===== Chip & sélection =====
        local chipCard = UI.Card(
            page,
            "Chip & sélection du raid",
            "MysteriousScientist via CommF_ RaidsNpc : Check (niveau/déblocages) et Select <raid> (achat). Normal : 100 000 Beli · Avancé (Phoenix, Dough) : 1 000 Fragments. Refusé si un fruit physique est porté.",
            "❖"
        )
        local raidDD
        raidDD = UI.Dropdown(chipCard, "Raid ciblé", Raid.RaidNames(), BF.Flags.raid.name or "Flame", function(v)
            saveFlag(BF.Flags.raid, "name", v)
        end)
        local chipRow = btnRow(chipCard)
        actBtn(chipRow, "Acheter le chip", "primary", 170, function()
            return Raid.BuyChip(raidDD.Get())
        end)
        actBtn(chipRow, "Vérifier niveau & déblocages", "ghost", 230, function()
            return Raid.UnlockStatus()
        end)
        UI.Note(
            chipCard,
            "Raids avancés : Phoenix et Dough exigent leur déblocage (SickScientist / CakeScientist + Red Key). Le serveur reste seul juge du niveau 1100, des fonds et du résultat.",
            "●"
        )

        -- ===== Auto raid =====
        local autoCard = UI.Card(
            page,
            "Auto raid",
            "Nettoie l'île en cours : ennemis les plus proches dans workspace.Enemies, sinon île la plus récente (_WorldOrigin.Locations, Island N). S'arrête après 3 morts consécutives. Rien n'est activé au chargement.",
            "⚔"
        )
        local raidToggle
        raidToggle = UI.Toggle(autoCard, "Activer l'auto raid", BF.Flags.raid.running == true, function(v)
            BF.Flags.raid.running = v
            if v then
                BF.Flags.raid.name = raidDD.Get()
                Raid.Reset()
                RState.status = "Démarrage…"
            else
                Raid.Stop()
            end
            BF.Save()
        end)
        UI.Toggle(
            autoCard,
            "Acheter le chip automatiquement s'il est absent",
            BF.Flags.raid.autoBuy == true,
            function(v)
                saveFlag(BF.Flags.raid, "autoBuy", v)
            end
        )
        UI.Toggle(
            autoCard,
            "Appuyer sur le bouton de départ (fireclickdetector)",
            BF.Flags.raid.pressButton == true,
            function(v)
                saveFlag(BF.Flags.raid, "pressButton", v)
            end
        )
        UI.Toggle(
            autoCard,
            "Auto éveil après un raid (Awakener Check / Awaken)",
            BF.Flags.raid.autoAwaken == true,
            function(v)
                saveFlag(BF.Flags.raid, "autoAwaken", v)
            end
        )
        UI.Toggle(
            autoCard,
            "Quitter la salle d'éveil après le raid (Awakener Teleport)",
            BF.Flags.raid.autoLeave == true,
            function(v)
                saveFlag(BF.Flags.raid, "autoLeave", v)
            end
        )
        UI.Slider(
            autoCard,
            "Rayon de recherche des ennemis (studs)",
            500,
            5000,
            tonumber(BF.Flags.raid.radius) or 3000,
            100,
            function(v)
                saveFlag(BF.Flags.raid, "radius", v)
            end
        )
        UI.Slider(
            autoCard,
            "Hauteur au-dessus de l'île (studs)",
            10,
            80,
            tonumber(BF.Flags.raid.height) or 30,
            5,
            function(v)
                saveFlag(BF.Flags.raid, "height", v)
            end
        )
        UI.Toggle(autoCard, "Se téléporter près des ennemis / îles", BF.Flags.raid.tpToTarget ~= false, function(v)
            saveFlag(BF.Flags.raid, "tpToTarget", v)
        end)
        UI.Toggle(
            autoCard,
            "Attaquer avec l'outil équipé (tool:Activate)",
            BF.Flags.raid.autoAttack ~= false,
            function(v)
                saveFlag(BF.Flags.raid, "autoAttack", v)
            end
        )
        UI.Toggle(autoCard, "Équiper automatiquement une arme du sac", BF.Flags.raid.autoEquip ~= false, function(v)
            saveFlag(BF.Flags.raid, "autoEquip", v)
        end)
        local raidStatusLabel = wrappedLabel(autoCard, "Statut : arrêté", 11.5, T.Sub)
        UI.Note(
            autoCard,
            "L'achat auto respecte les mêmes garde-fous que le bouton (niveau, déblocage, fruit physique) et attend 10 min après un refus. Le bouton de départ (Map.RaidSummon2 / RaidSummon) et les îles Island N viennent de scripts publics (LEAD) : sans fireclickdetector ou si le bouton est introuvable, appuie / déplace-toi manuellement.",
            "!"
        )

        -- ===== Éveil =====
        local wakeCard = UI.Card(
            page,
            "Éveil (Awakener)",
            "CommF_ Awakener : Check (0 pas dans la salle, 1 fruit non éveillable, { Key, Cost } sinon), Awaken (1 éveillé, 0 pas assez de Fragments), Teleport (1 retour).",
            "✦"
        )
        local wakeRow = btnRow(wakeCard)
        actBtn(wakeRow, "Vérifier le prochain skill", "ghost", 200, function()
            return Raid.AwakenCheck()
        end)
        actBtn(wakeRow, "Éveiller le prochain skill", "primary", 190, function()
            local ok, msg = Raid.Awaken()
            return ok, msg
        end)
        actBtn(wakeRow, "Quitter la salle d'éveil", "ghost", 190, function()
            return Raid.AwakenTeleport()
        end)
        local awakenLabel = wrappedLabel(wakeCard, "Éveil : " .. tostring(RState.awaken), 11.5, T.Sub)

        -- ===== Phoenix & Dough =====
        local unlockCard = UI.Card(
            page,
            "Phoenix & Dough (déblocages)",
            "SickScientist Check / Heal (Phoenix) · CakeScientist Check + Red Key + RaidsNpc Select Dough (Dough, 1 000 Fragments).",
            "◆"
        )
        local unlockRow = btnRow(unlockCard)
        actBtn(unlockRow, "Vérifier les déblocages", "ghost", 190, function()
            return Raid.UnlockStatus()
        end)
        actBtn(unlockRow, "Soigner le Sick Scientist", "primary", 200, function()
            return Raid.HealSick()
        end)
        actBtn(unlockRow, "Acheter le chip Dough", "ghost", 180, function()
            return Raid.UnlockDough()
        end)
        local unlockLabel = wrappedLabel(unlockCard, "Déblocages : " .. tostring(RState.unlock), 11.5, T.Sub)
        UI.Note(
            unlockCard,
            "Le chip Dough exige le Cake Scientist libéré, la Red Key en poche, aucun fruit physique porté et 1 000 Fragments (le serveur refuse sinon avec sa propre phrase).",
            "●"
        )

        -- ===== Donjon =====
        local dCard = UI.Card(
            page,
            "Donjon",
            "Niveau 1100 requis. Modules.Net RF/DungeonNPCNetworkFunction (TeleportToDungeonHub, GetDungeonEnergy, TeleportBack), DungeonShared.DataRemote (GetData), run via ExplorerGUID dans DungeonReplicationObjects.",
            "▣"
        )
        local dungeonRunLabel = wrappedLabel(dCard, Raid.DungeonRunLine(), 11.5, T.Sub)
        local dungeonInfoLabel = wrappedLabel(dCard, "Donjon : " .. tostring(RState.dungeon), 11.5, T.Sub)
        local dungeonRow = btnRow(dCard)
        actBtn(dungeonRow, "Énergie et étages", "ghost", 160, function()
            return Raid.DungeonInfo()
        end)
        actBtn(dungeonRow, "Aller au Dungeon Hub", "primary", 185, function()
            return Raid.DungeonHub()
        end)
        actBtn(dungeonRow, "Retour à ma mer", "ghost", 150, function()
            return Raid.DungeonBack()
        end)
        UI.Note(
            dCard,
            "Voyage et statut uniquement : le menu ne lance pas de donjon (aucune file d'attente ou carte de buff confirmée côté client). Le dossier de run est cherché à mark.Parent.Parent (référence DungeonClient) puis dans les ancêtres qui portent CurrentExploredLevel / DeadEnemies / TotalEnemies / TimeLeft.",
            "!"
        )

        UI.Note(
            page,
            "Toutes les actions passent par les remotes réels résolus dynamiquement ; le serveur reste seul juge (niveau, fonds, fruits, anti-triche). Les îles de raid et le bouton de départ sont marqués LEAD car issus de scripts publics et non du code client.",
            "●"
        )

        local function refreshRaidUi()
            local raiding = Raid.IsRaiding()
            local left = Raid.TimeLeft()
            raidLineLabel.Text = Raid.RaidLine()
            raidLineLabel.TextColor3 = raiding and T.Ok or T.Sub
            local timerTxt = "inactif"
            if left then
                local s = math.max(0, math.floor(left))
                timerTxt = string.format("%d:%02d", math.floor(s / 60), s % 60)
            end
            chipLineLabel.Text = "Chip Special Microchip : "
                .. (Raid.HasChip() and "tenu" or "aucun")
                .. " · Timer serveur : "
                .. timerTxt
                .. " · Raids terminés : "
                .. tostring(RState.done)
            local running = BF.Flags.raid.running == true
            local err = tostring(RState.lastError or "") ~= ""
            local statusText = "Statut : " .. tostring(RState.status)
            if err then
                statusText = statusText .. " — erreur : " .. tostring(RState.lastError)
            end
            raidStatusLabel.Text = statusText
            raidStatusLabel.TextColor3 = running and (err and T.Danger or T.Ok) or T.Sub
            if raidToggle.Get() ~= running then
                raidToggle.Set(running, true)
            end
            awakenLabel.Text = "Éveil : " .. tostring(RState.awaken)
            unlockLabel.Text = "Déblocages : " .. tostring(RState.unlock)
            local inDungeon = Raid.InDungeon()
            dungeonRunLabel.Text = Raid.DungeonRunLine()
            dungeonRunLabel.TextColor3 = inDungeon and T.Ok or T.Sub
            dungeonInfoLabel.Text = "Donjon : " .. tostring(RState.dungeon)
        end

        page.OnShow = function()
            local names = Raid.RaidNames()
            if #names > 0 then
                raidDD.SetOptions(names, true)
                local selected = BF.Flags.raid.name or "Flame"
                local found = false
                for _, n in ipairs(names) do
                    if n == selected then
                        found = true
                        break
                    end
                end
                local pick = found and selected or names[1]
                if pick ~= selected then
                    BF.Flags.raid.name = pick
                end
                raidDD.Set(pick, true)
            end
            refreshRaidUi()
        end

        refreshRaidUi()

        local uiAcc = 0
        BF.Bind(RunService.Heartbeat, function(dt)
            uiAcc = uiAcc + dt
            if uiAcc < 0.5 then
                return
            end
            uiAcc = 0
            refreshRaidUi()
        end)
    end

    -- ===================== FARM & COLLECTE =====================
    do
        local page = UI.Page(
            "farm",
            "Farm & collecte",
            "Coffres, baies et fruits réels du serveur, plus l'auto-attaque pour la maîtrise",
            function(host)
                UI.Badge(host, "Chemins réels", T.Accent)
            end
        )

        local ccard = UI.Card(
            page,
            "Collecte automatique",
            "Coffres tagués _ChestTagged (sauf IsDisabled), buissons BerryBush et fruits au sol avec Handle.",
            "☘"
        )
        UI.Toggle(ccard, "Collecter les coffres", BF.Flags.collect.chests, function(v)
            BF.Flags.collect.chests = v
        end)
        UI.Toggle(ccard, "Ramasser les baies (BerryBush)", BF.Flags.collect.berries, function(v)
            BF.Flags.collect.berries = v
        end)
        UI.Toggle(ccard, "Collecter les fruits au sol", BF.Flags.collect.fruits, function(v)
            BF.Flags.collect.fruits = v
        end)
        UI.Slider(ccard, "Rayon de collecte (studs)", 100, 5000, BF.Flags.collect.radius or 1000, 100, function(v)
            BF.Flags.collect.radius = v
        end)
        local statusLabel = UI.Label(ccard, "Prêt.", 11, T.Sub, FONT, {
            Size = UDim2.new(1, 0, 0, 18),
            TextTruncate = Enum.TextTruncate.AtEnd,
        })

        local mcard = UI.Card(
            page,
            "Maîtrise",
            "Auto-attaque l'outil équipé (4 attaques/s) pour monter la maîtrise de l'arme.",
            "✛"
        )
        UI.Toggle(mcard, "Auto-attaque (maîtrise)", BF.Flags.collect.attack, function(v)
            BF.Flags.collect.attack = v
        end)

        local icard = UI.Card(
            page,
            "Niveau · argent · fragments · objets",
            "Ce que la collecte rapporte est décidé par le serveur. Pour le niveau et les fragments, les pages existantes restent les plus fiables.",
            "ℹ"
        )
        UI.Note(icard, "Niveau : auto farm PNJ / Boss (page Blox Fruits) ou raid (page Raids & Donjons).", "◆")
        UI.Note(icard, "Argent et objets : coffres et fruits collectés, vente de poissons (page Blox Fruits).", "◆")
        UI.Note(icard, "Fragments : raids et récompenses serveur (page Raids & Donjons).", "◆")
        local navRow = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, icard)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, navRow)
        UI.Button(navRow, "Ouvrir Blox Fruits", "primary", function()
            UI.Show("bloxfruits")
        end, 170)
        UI.Button(navRow, "Ouvrir Raids", "ghost", function()
            UI.Show("raid")
        end, 140)

        local sacc = 0
        BF.Bind(RunService.Heartbeat, function(dt)
            sacc = sacc + dt
            if sacc < 0.5 then
                return
            end
            sacc = 0
            local Collect = BF.Features.Collect
            if Collect then
                local text = Collect.Status()
                statusLabel.Text = text
            end
        end)
    end

    -- ===================== PARAMÈTRES =====================
    do
        local page = UI.Page(
            "settings",
            "Paramètres",
            "Raccourcis, interface, configuration et informations sur le menu",
            function(host)
                UI.Badge(host, "v" .. BF.Version, T.Accent)
            end
        )

        local icard = UI.Card(
            page,
            "Interface et raccourcis",
            "Le menu reste chargé même masqué ; le raccourci global permet de le réafficher.",
            "⚙"
        )
        UI.Keybind(icard, "Raccourci afficher/masquer", BF.Flags.ui.toggleKey, function(v)
            saveFlag(BF.Flags.ui, "toggleKey", v)
        end)
        UI.Keybind(icard, "Touche panic (désactive tout)", BF.Flags.ui.panicKey, function(v)
            saveFlag(BF.Flags.ui, "panicKey", v)
        end)
        UI.Slider(icard, "Échelle de l'interface (%)", 70, 120, BF.Flags.ui.scale or 100, 5, function(v)
            saveFlag(BF.Flags.ui, "scale", v)
            UI.SetUserScale(v)
        end)

        local ccard = UI.Card(page, "Configuration", "Les réglages sont sauvegardés dans BloxFruitsMenu.json", "▣")
        local brow = UI.New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
        }, ccard)
        UI.New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
        }, brow)
        UI.Button(brow, "Sauvegarder", "primary", function()
            BF.Save()
            BF.Notify("Configuration sauvegardée.", "ok")
        end, 130)
        UI.Button(brow, "Réinitialiser", "ghost", function()
            UI.Confirm(
                "Réinitialiser les réglages ?",
                "Les préférences sauvegardées seront supprimées. Les fonctions actives seront désactivées ; recharge le script pour que l'interface reprenne les valeurs par défaut.",
                function()
                    if type(delfile) == "function" then
                        pcall(delfile, BF.ConfigFile)
                    end
                    BF.Flags = BF.Copy(BF.Defaults)
                    if BF.Panic then
                        BF.Panic()
                    end
                    BF.Save()
                    BF.Notify("Réglages réinitialisés. Recharge le script pour rafraîchir l'interface.", "ok")
                end
            )
        end, 130)
        UI.Button(brow, "Panic", "danger", function()
            if BF.Panic then
                BF.Panic()
            end
            UI.Hide()
            BF.Notify("Panic : toutes les fonctions ont été désactivées.", "warn")
        end, 100)
        UI.Button(brow, "Décharger", "danger", function()
            UI.Confirm(
                "Décharger le menu ?",
                "Le menu sera retiré et toutes les modifications locales (vitesse, vol, fullbright, ESP, aimbot) seront restaurées.",
                function()
                    BF.Unload()
                end
            )
        end, 120)

        local infocard = UI.Card(page, "Informations", "Transparence sur les limites du menu", "ℹ")
        UI.KeyValue(infocard, "Version", BF.Version)
        UI.KeyValue(infocard, "Executor", BF.ExecutorName())
        UI.KeyValue(
            infocard,
            "Drawing API",
            type(Drawing) == "table" and "disponible" or "indisponible",
            type(Drawing) == "table" and T.Ok or T.Warn
        )
        UI.KeyValue(infocard, "Fichier de config", BF.ConfigFile)
        UI.Note(
            infocard,
            "Aucune injection, aucun hook, aucune modification des fichiers ou de la mémoire du jeu. Les fonctions restent locales et réversibles.",
            "✓"
        )
        UI.Note(
            infocard,
            "Les valeurs dépendantes du build (remotes Blox Fruits, noms des objets) ne sont pas devinées : utilise l'explorateur et le testeur.",
            "◆"
        )
    end
end


-- ===== 99_main.lua =====
-- Blox Fruits Menu - 99_main.lua
-- Bootstrap : chargement de la config, creation de la fenetre, modules, pages, raccourcis.

local UIS = game:GetService("UserInputService")

if BF.Loaded then
    BF.Notify("Le menu est déjà chargé. Utilise Paramètres > Décharger pour le retirer.", "warn")
    return
end

BF.Load()
BF.UI.SetUserScale(BF.Flags.ui.scale or 100)
BF.UI.CreateWindow()
BF.Features.Init()
BF.Pages.Build()
BF.UI.Show("dashboard")

-- Œuf de Pâques : à minuit, la lune parle.
pcall(function()
    if os.date("*t").hour == 0 then
        BF.Notify("☾ Il est minuit : la lune est à toi.", "info")
    end
end)

function BF.Panic()
    BF.Flags.aimbot.enabled = false
    BF.Flags.aimbot.autoClick = false
    BF.Flags.esp.enabled = false
    BF.Flags.esp.objects = false
    BF.Flags.movement.fly = false
    BF.Flags.movement.noclip = false
    BF.Flags.movement.infJump = false
    BF.Flags.movement.speed = 16
    BF.Flags.movement.jump = 50
    BF.Flags.world.fullbright = false
    BF.Flags.world.noFog = false
    BF.Flags.farm.running = false
    BF.Flags.farm.autoMob = false
    BF.Flags.farm.autoBoss = false
    BF.Flags.raid.running = false
    BF.Flags.raid.autoBuy = false
    BF.Flags.raid.autoAwaken = false
    BF.Flags.raid.autoLeave = false
    BF.Flags.collect.chests = false
    BF.Flags.collect.berries = false
    BF.Flags.collect.fruits = false
    BF.Flags.collect.attack = false
    if BF.Features.BloxFruits and BF.Features.BloxFruits.Stop then
        pcall(BF.Features.BloxFruits.Stop)
    end
    BF.Features.RestoreAll()
    BF.Save()
end

BF.Bind(UIS.InputBegan, function(input)
    if UIS:GetFocusedTextBox() then
        return
    end
    local key
    if input.KeyCode ~= Enum.KeyCode.Unknown then
        key = input.KeyCode.Name
    else
        key = input.UserInputType.Name
    end
    if key == tostring(BF.Flags.ui.toggleKey) then
        BF.UI.ToggleWindow()
    elseif key == tostring(BF.Flags.ui.panicKey) then
        BF.Panic()
        BF.UI.Hide()
        BF.Notify("Panic : toutes les fonctions sont désactivées.", "warn")
    end
end)

BF.UI.SetStatus("Prêt · client-side", "ok")
BF.Loaded = true
BF.Notify("Menu chargé — v" .. BF.Version .. ". Raccourci : " .. tostring(BF.Flags.ui.toggleKey), "ok")


