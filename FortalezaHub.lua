--[[
    FORTALEZA HUB | V2.5
    Para Delta Executor (Android) - Luau
    Interfaz: PVP / UTILIDAD / ADMIN ABUSE / CONFIGURACIÓN / DISCORD.
    Uso previsto: SOLO entornos propios, privados o autorizados.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local VERSION = "V2.5"

-- Evitar duplicados
do
    local ok, env = pcall(function() return getgenv() end)
    if ok and type(env) == "table" and type(env.FortalezaHubCleanup) == "function" then
        pcall(env.FortalezaHubCleanup)
    end
end

local connections = {}

local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function getChar()
    return LocalPlayer.Character
end

local function getHumanoid()
    local char = getChar()
    return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function getRoot()
    local char = getChar()
    return char and char:FindFirstChild("HumanoidRootPart") or nil
end

local State = {
    goodOn = false,
    autoHitOn = false,
    speedOn = false,
    speedValue = 50,
    jumpOn = false,
    jumpValue = 100,
    infJumpOn = false,
    noclipOn = false,
    flyOn = false,
    flySpeed = 50,
    espOn = false,
    espPetsOn = false,
    allTradeOn = false,
    speedTimerOn = false,
    speedTimerValue = 2,
    speedStopDuration = 1,
}

----------------------------------------------------------------------
-- FUNCIONES
----------------------------------------------------------------------

-- SPEED
local Speed = {conn = nil, lastHum = nil, original = 16}

function Speed.start()
    if Speed.conn then return end
    Speed.conn = RunService.Heartbeat:Connect(function()
        local hum = getHumanoid()
        if not hum then return end
        if hum ~= Speed.lastHum then
            Speed.lastHum = hum
            Speed.original = hum.WalkSpeed
        end
        if hum.WalkSpeed ~= State.speedValue then
            hum.WalkSpeed = State.speedValue
        end
    end)
end

function Speed.stop()
    if Speed.conn then
        Speed.conn:Disconnect()
        Speed.conn = nil
    end
    local hum = getHumanoid()
    if hum and Speed.lastHum == hum then
        hum.WalkSpeed = Speed.original
    end
    Speed.lastHum = nil
    Speed.original = 16
end

-- TIMER DE SPEED HACK
local SpeedTimer = {
    token = 0,
    active = false,
}

function SpeedTimer.start()
    SpeedTimer.token += 1
    local myToken = SpeedTimer.token

    if SpeedTimer.active then return end
    SpeedTimer.active = true

    task.spawn(function()
        while SpeedTimer.token == myToken and State.speedTimerOn and State.speedOn do
            task.wait(State.speedTimerValue)

            if SpeedTimer.token ~= myToken or not State.speedTimerOn or not State.speedOn then
                break
            end

            if Speed.conn then
                Speed.conn:Disconnect()
                Speed.conn = nil
            end

            local hum = getHumanoid()
            if hum and Speed.lastHum == hum then
                hum.WalkSpeed = Speed.original
            end
            Speed.lastHum = nil
            Speed.original = 16

            task.wait(State.speedStopDuration)

            if SpeedTimer.token ~= myToken or not State.speedTimerOn or not State.speedOn then
                break
            end

            Speed.start()
        end

        SpeedTimer.active = false
    end)
end

function SpeedTimer.stop()
    SpeedTimer.token += 1
    SpeedTimer.active = false
end

-- SALTO
local Jump = {conn = nil, lastHum = nil, origPower = 50, origHeight = 7.2}

function Jump.start()
    if Jump.conn then return end
    Jump.conn = RunService.Heartbeat:Connect(function()
        local hum = getHumanoid()
        if not hum then return end

        if hum ~= Jump.lastHum then
            Jump.lastHum = hum
            Jump.origPower = hum.JumpPower
            Jump.origHeight = hum.JumpHeight
        end

        if hum.UseJumpPower then
            if hum.JumpPower ~= State.jumpValue then
                hum.JumpPower = State.jumpValue
            end
        else
            local height = (State.jumpValue ^ 2) / (2 * workspace.Gravity)
            if math.abs(hum.JumpHeight - height) > 0.01 then
                hum.JumpHeight = height
            end
        end
    end)
end

function Jump.stop()
    if Jump.conn then
        Jump.conn:Disconnect()
        Jump.conn = nil
    end

    local hum = getHumanoid()
    if hum and Jump.lastHum == hum then
        hum.JumpPower = Jump.origPower
        hum.JumpHeight = Jump.origHeight
    end

    Jump.lastHum = nil
    Jump.origPower = 50
    Jump.origHeight = 7.2
end

-- I.S
local InfJump = {conn = nil, last = 0}

function InfJump.start()
    if InfJump.conn then return end

    InfJump.conn = UserInputService.JumpRequest:Connect(function()
        if not State.infJumpOn then return end

        local now = os.clock()
        if now - InfJump.last < 0.12 then return end
        InfJump.last = now

        local hum = getHumanoid()
        local root = getRoot()
        if not hum or not root or hum.Health <= 0 then return end

        hum:ChangeState(Enum.HumanoidStateType.Jumping)

        if hum.FloorMaterial == Enum.Material.Air then
            local power = hum.UseJumpPower
                and hum.JumpPower
                or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
            local v = root.AssemblyLinearVelocity

            if v.Y < power then
                root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
            end
        end
    end)
end

function InfJump.stop()
    if InfJump.conn then
        InfJump.conn:Disconnect()
        InfJump.conn = nil
    end
end

-- NOCLIP
local Noclip = {conn = nil, changed = setmetatable({}, {__mode = "k"})}

function Noclip.start()
    if Noclip.conn then return end
    Noclip.conn = RunService.Stepped:Connect(function()
        local char = getChar()
        if not char then return end
        for _, part in ipairs(char:GetChildren()) do
            if part:IsA("BasePart") and part.CanCollide then
                Noclip.changed[part] = part.CanCollide
                part.CanCollide = false
            end
        end
    end)
end

function Noclip.stop()
    if Noclip.conn then
        Noclip.conn:Disconnect()
        Noclip.conn = nil
    end
    for part, orig in pairs(Noclip.changed) do
        if part.Parent then part.CanCollide = orig end
    end
    Noclip.changed = setmetatable({}, {__mode = "k"})
end

-- VUELO
local Fly = {conn = nil, att = nil, lv = nil}

local function flyClearObjects()
    if Fly.lv then Fly.lv:Destroy() Fly.lv = nil end
    if Fly.att then Fly.att:Destroy() Fly.att = nil end
end

function Fly.start()
    if Fly.conn then return end
    Fly.conn = RunService.Heartbeat:Connect(function()
        local root = getRoot()
        local hum = getHumanoid()
        local cam = workspace.CurrentCamera

        if not root or not hum or not cam then
            flyClearObjects()
            return
        end

        if not Fly.lv or not Fly.lv.Parent or not Fly.att or Fly.att.Parent ~= root then
            flyClearObjects()

            local att = Instance.new("Attachment")
            att.Name = "FH_FlyAttachment"
            att.Parent = root

            local lv = Instance.new("LinearVelocity")
            lv.Name = "FH_FlyVelocity"
            lv.Attachment0 = att
            lv.RelativeTo = Enum.ActuatorRelativeTo.World
            lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
            lv.MaxForce = math.huge
            lv.VectorVelocity = Vector3.zero
            lv.Parent = root

            Fly.att = att
            Fly.lv = lv
        end

        local move = hum.MoveDirection
        local vel = Vector3.zero

        if move.Magnitude > 0.05 then
            local camCF = cam.CFrame
            local look = camCF.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)

            if flatLook.Magnitude > 0.001 and flatRight.Magnitude > 0.001 then
                flatLook = flatLook.Unit
                flatRight = flatRight.Unit
                local f = move:Dot(flatLook)
                local r = move:Dot(flatRight)
                vel = look * f + flatRight * r
                if vel.Magnitude > 1 then vel = vel.Unit end
            end
        end

        Fly.lv.VectorVelocity = vel * State.flySpeed
    end)
end

function Fly.stop()
    if Fly.conn then
        Fly.conn:Disconnect()
        Fly.conn = nil
    end
    flyClearObjects()
end

-- GOOD MODE
local Good = {
    healthConn = nil,
    charConn = nil,
    loop = nil,
    walk = 16,
    jumpPower = 50,
    jumpHeight = 7.2,
    anchoredChanged = {},
}

local function goodSaveStats(hum)
    if hum.WalkSpeed > 0 then Good.walk = hum.WalkSpeed end
    if hum.JumpPower > 0 then Good.jumpPower = hum.JumpPower end
    if hum.JumpHeight > 0 then Good.jumpHeight = hum.JumpHeight end
end

local function goodBind(hum)
    if Good.healthConn then
        Good.healthConn:Disconnect()
        Good.healthConn = nil
    end

    goodSaveStats(hum)

    Good.healthConn = hum.HealthChanged:Connect(function(health)
        if State.goodOn and health > 0 and health < hum.MaxHealth then
            hum.Health = hum.MaxHealth
        end
    end)

    if hum.Health > 0 then hum.Health = hum.MaxHealth end
end

local function goodAntiFreeze()
    local char = getChar()
    local hum = getHumanoid()
    if not char or not hum or hum.Health <= 0 then return end

    if hum.PlatformStand then hum.PlatformStand = false end

    local st = hum:GetState()
    if st == Enum.HumanoidStateType.PlatformStanding
        or st == Enum.HumanoidStateType.Physics
        or st == Enum.HumanoidStateType.Ragdoll then
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end

    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and part.Anchored then
            Good.anchoredChanged[part] = true
            part.Anchored = false
        end
    end

    if hum.WalkSpeed <= 0 then
        hum.WalkSpeed = State.speedOn and State.speedValue or Good.walk
    end

    if hum.UseJumpPower then
        if hum.JumpPower <= 0 then hum.JumpPower = Good.jumpPower end
    elseif hum.JumpHeight <= 0 then
        hum.JumpHeight = Good.jumpHeight
    end
end

function Good.start()
    local hum = getHumanoid()
    if hum then goodBind(hum) end

    if not Good.charConn then
        Good.charConn = LocalPlayer.CharacterAdded:Connect(function(char)
            local h = char:WaitForChild("Humanoid", 10)
            if h and State.goodOn then goodBind(h) end
        end)
    end

    if not Good.loop then
        Good.loop = RunService.Heartbeat:Connect(function()
            if State.goodOn then pcall(goodAntiFreeze) end
        end)
    end
end

function Good.stop()
    if Good.healthConn then Good.healthConn:Disconnect() Good.healthConn = nil end
    if Good.charConn then Good.charConn:Disconnect() Good.charConn = nil end
    if Good.loop then Good.loop:Disconnect() Good.loop = nil end

    local hum = getHumanoid()
    if hum then
        if hum.WalkSpeed <= 0 then hum.WalkSpeed = Good.walk end
        if hum.UseJumpPower then
            if hum.JumpPower <= 0 then hum.JumpPower = Good.jumpPower end
        elseif hum.JumpHeight <= 0 then
            hum.JumpHeight = Good.jumpHeight
        end
    end

    for part in pairs(Good.anchoredChanged) do
        if part.Parent then part.Anchored = true end
    end
    Good.anchoredChanged = {}
end

-- AUTO HIT
local AutoHit = {
    token = 0,
    npcs = {},
    lastScan = 0,
    range = 12,
}

local function autoHitScan()
    local list = {}
    local myChar = getChar()

    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Humanoid") and d.Parent and d.Parent ~= myChar
            and not Players:GetPlayerFromCharacter(d.Parent)
            and d.Health > 0 then
            table.insert(list, d)
        end
    end

    AutoHit.npcs = list
    AutoHit.lastScan = os.clock()
end

function AutoHit.start()
    AutoHit.token += 1
    local myToken = AutoHit.token

    task.spawn(function()
        while AutoHit.token == myToken do
            if os.clock() - AutoHit.lastScan > 2 then
                pcall(autoHitScan)
            end

            local char = getChar()
            local root = getRoot()
            local tool = char and char:FindFirstChildOfClass("Tool")

            if root and tool and tool.Parent == char then
                local bestHum, bestDist = nil, AutoHit.range
                for _, hum in ipairs(AutoHit.npcs) do
                    local model = hum.Parent
                    local npcRoot = model and model:FindFirstChild("HumanoidRootPart")
                    if npcRoot and hum.Health > 0 then
                        local d = (npcRoot.Position - root.Position).Magnitude
                        if d <= bestDist then
                            bestDist = d
                            bestHum = hum
                        end
                    end
                end

                if bestHum then
                    local npcRoot = bestHum.Parent:FindFirstChild("HumanoidRootPart")
                    local handle = tool:FindFirstChild("Handle")

                    if handle and handle:IsA("BasePart") and npcRoot then
                        local origCF = handle.CFrame
                        local mid = root.Position:Lerp(npcRoot.Position, 0.5)
                        handle.CFrame = CFrame.new(mid)
                        pcall(function() tool:Activate() end)
                        task.wait(0.05)
                        if handle and handle.Parent then
                            handle.CFrame = origCF
                        end
                    else
                        pcall(function() tool:Activate() end)
                    end
                end
            end

            task.wait(0.15)
        end
    end)
end

function AutoHit.stop()
    AutoHit.token += 1
    table.clear(AutoHit.npcs)
end

----------------------------------------------------------------------
-- INTERFAZ
----------------------------------------------------------------------

local BLACK = Color3.fromRGB(0, 0, 0)
local WHITE = Color3.fromRGB(255, 255, 255)
local RED_TOP = Color3.fromRGB(255, 70, 70)
local RED_BOT = Color3.fromRGB(150, 0, 0)
local SEL_TOP = Color3.fromRGB(255, 130, 130)
local SEL_BOT = Color3.fromRGB(205, 20, 20)
local GREEN_TOP = Color3.fromRGB(110, 235, 90)
local GREEN_BOT = Color3.fromRGB(25, 130, 25)
local FONT = Enum.Font.FredokaOne

local function applyGradient(obj, top, bottom)
    local g = Instance.new("UIGradient")
    g.Rotation = 90
    g.Color = ColorSequence.new(top, bottom)
    g.Parent = obj
    return g
end

local function applyStroke(obj, thickness, color)
    local s = Instance.new("UIStroke")
    s.Thickness = thickness
    s.Color = color or BLACK
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

local function applyCorner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = obj
    return c
end

local function styleText(obj, size, maxScaled)
    obj.Font = FONT
    obj.TextColor3 = WHITE
    obj.TextStrokeColor3 = BLACK
    obj.TextStrokeTransparency = 0

    if maxScaled then
        obj.TextScaled = true
        local c = Instance.new("UITextSizeConstraint")
        c.MaxTextSize = size
        c.MinTextSize = 8
        c.Parent = obj
    else
        obj.TextSize = size
    end
end

----------------------------------------------------------------------
-- IDIOMA
----------------------------------------------------------------------

local Lang = {
    current = "es",
    file = "FortalezaHub_idioma.txt",
    listeners = {},
    en = {
        ["Filtrar funciones..."] = "Filter features...",
        ["Sin resultados"] = "No results",
        ["🛠️ UTILIDAD"] = "🛠️ UTILITY",
        ["⚙️ CONFIGURACIÓN"] = "⚙️ SETTINGS",
        ["🚧 PRÓXIMAMENTE..."] = "🚧 COMING SOON...",
        ["Velocidad"] = "Speed",
        ["Salto"] = "Jump",
        ["Fuerza de Salto"] = "Jump Power",
        ["Vuelo"] = "Fly",
        ["Velocidad de Vuelo"] = "Fly Speed",
        ["Idioma"] = "Language",
        ["Común"] = "Common",
        ["Poco común"] = "Uncommon",
        ["Rara"] = "Rare",
        ["Épica"] = "Epic",
        ["Legendaria"] = "Legendary",
        ["Mítica"] = "Mythic",
        ["Secreto"] = "Secret",
        ["Divino"] = "Divine",
        ["ORO"] = "GOLD",
        ["DIAMANTE"] = "DIAMOND",
        ["Rareza ?"] = "Rarity ?",
        ["BUSCAR"] = "SEARCH",
        ["Buscar"] = "Search",
        ["Pulsa BUSCAR para ver las mascotas del mapa"] = "Tap SEARCH to see the pets on the map",
        ["⚠ Esa mascota ya no está. Pulsa BUSCAR."] = "⚠ That pet is gone. Tap SEARCH.",
        ["⚠ Tu personaje no está disponible."] = "⚠ Your character is not available.",
        ["✓ Teletransportado a "] = "✓ Teleported to ",
        ["No se ha encontrado ninguna mascota ahora mismo"] = "No pets found right now",
        ["Ninguna mascota con esos filtros (hay %d en total)"] = "No pets match those filters (%d in total)",
        ["%d de %d mascotas · toca una para ir"] = "%d of %d pets · tap one to go",
        ["⚠ Error al buscar mascotas"] = "⚠ Error while searching for pets",
        ["¡Únete a nuestro discord para mantenerte informado de Fortaleza Hub!"] = "Join our Discord to stay up to date with Fortaleza Hub!",
        ["COPIAR LINK"] = "COPY LINK",
        ["✓ ¡COPIADO!"] = "✓ COPIED!",
        ["MANTÉN EL LINK"] = "HOLD THE LINK",
        ["Cargando interfaz..."] = "Loading interface...",
        ["Preparando funciones..."] = "Preparing features...",
        ["¡Listo!"] = "Ready!",
        ["Buscando..."] = "Searching...",
        ["Tiempo de Velocidad"] = "Speed Time",
        ["Auto Speed"] = "Auto Speed",
        ["All Trade"] = "All Trade",
    },
}

local function T(text)
    if Lang.current == "en" then
        return Lang.en[text] or text
    end
    return text
end

function Lang.bind(fn)
    table.insert(Lang.listeners, fn)
    fn()
end

function Lang.set(code)
    Lang.current = code == "en" and "en" or "es"

    pcall(function() writefile(Lang.file, Lang.current) end)

    for _, fn in ipairs(Lang.listeners) do
        local ok, err = pcall(fn)
        if not ok then warn("[FortalezaHub] " .. tostring(err)) end
    end
end

pcall(function()
    if isfile(Lang.file) and readfile(Lang.file) == "en" then
        Lang.current = "en"
    end
end)

local function makeRedButton(parent, text, size, position, textSize)
    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.Size = size
    btn.Position = position
    btn.Text = text
    btn.TextWrapped = true
    styleText(btn, textSize, true)
    applyCorner(btn, 5)
    applyStroke(btn, 3)
    local grad = applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = parent
    return btn, grad
end

local function getGuiParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and typeof(ui) == "Instance" then return ui end

    ok, ui = pcall(function() return game:GetService("CoreGui") end)
    if ok and typeof(ui) == "Instance" then return ui end

    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "FortalezaHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

do
    local ok = pcall(function() gui.Parent = getGuiParent() end)
    if not ok or not gui.Parent then
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
end

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.new(0.5, 0, 0.5, 0)
root.Size = UDim2.fromOffset(560, 300)
root.Parent = gui

local uiScale = Instance.new("UIScale")
uiScale.Parent = root

local function updateScale()
    local vp = gui.AbsoluteSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    uiScale.Scale = math.max(0.4, math.min(1, (vp.X * 0.94) / 560, (vp.Y * 0.9) / 300))
end

updateScale()
track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

local PANEL_W, PANEL_H, BAR_H = 324, 262, 38

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(118, 0)
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
panel.BackgroundTransparency = 0.25
panel.BorderSizePixel = 0
panel.Parent = root
applyCorner(panel, 4)
applyStroke(panel, 4)

local topbar = Instance.new("Frame")
topbar.Name = "TopBar"
topbar.Size = UDim2.new(1, 0, 0, BAR_H)
topbar.BackgroundColor3 = WHITE
topbar.BorderSizePixel = 0
topbar.Parent = panel
applyCorner(topbar, 4)
applyGradient(topbar, RED_TOP, RED_BOT)

local barLine = Instance.new("Frame")
barLine.Size = UDim2.new(1, 0, 0, 3)
barLine.Position = UDim2.new(0, 0, 1, -3)
barLine.BackgroundColor3 = BLACK
barLine.BorderSizePixel = 0
barLine.Parent = topbar

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 0)
title.Size = UDim2.new(1, -86, 1, -3)
title.Text = "FORTALEZA HUB"
title.TextXAlignment = Enum.TextXAlignment.Left
styleText(title, 26, true)
title.Parent = topbar

local minBtn = makeRedButton(topbar, "-", UDim2.fromOffset(30, 28), UDim2.new(1, -70, 0, 4), 24)
local closeBtn = makeRedButton(topbar, "X", UDim2.fromOffset(30, 28), UDim2.new(1, -36, 0, 4), 22)

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.Position = UDim2.fromOffset(6, BAR_H + 6)
scroll.Size = UDim2.new(1, -12, 1, -(BAR_H + 12))
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = Color3.fromRGB(220, 30, 30)
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scroll

local searchBar = Instance.new("Frame")
searchBar.Name = "SearchBar"
searchBar.Position = UDim2.fromOffset(118, PANEL_H + 4)
searchBar.Size = UDim2.fromOffset(PANEL_W, 34)
searchBar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
searchBar.BackgroundTransparency = 0.25
searchBar.BorderSizePixel = 0
searchBar.Parent = root
applyCorner(searchBar, 4)
applyStroke(searchBar, 3)

local searchLabel = Instance.new("TextLabel")
searchLabel.BackgroundTransparency = 1
searchLabel.Position = UDim2.fromOffset(8, 0)
searchLabel.Size = UDim2.new(0, 62, 1, 0)
searchLabel.TextXAlignment = Enum.TextXAlignment.Left
Lang.bind(function() searchLabel.Text = T("Buscar") end)
styleText(searchLabel, 18, true)
searchLabel.Parent = searchBar

local searchBox = Instance.new("TextBox")
searchBox.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
searchBox.BackgroundTransparency = 0.2
searchBox.BorderSizePixel = 0
searchBox.Position = UDim2.new(0, 74, 0, 4)
searchBox.Size = UDim2.new(1, -80, 1, -8)
searchBox.Font = Enum.Font.GothamBold
searchBox.TextSize = 14
searchBox.TextColor3 = WHITE
Lang.bind(function()
    searchBox.PlaceholderText = T("Filtrar funciones...")
end)
searchBox.PlaceholderColor3 = Color3.fromRGB(170, 170, 170)
searchBox.Text = ""
searchBox.ClearTextOnFocus = false
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.Parent = searchBar
applyCorner(searchBox, 3)
applyStroke(searchBox, 2)

local rows = {}
local rowOrder = 0
local currentTab = "PVP"
local tabButtons = {}

local noResults = Instance.new("TextLabel")
noResults.BackgroundTransparency = 1
noResults.Size = UDim2.new(1, -10, 0, 50)
Lang.bind(function()
    noResults.Text = T("Sin resultados")
end)
noResults.LayoutOrder = 100000
noResults.Visible = false
styleText(noResults, 20)
noResults.Parent = scroll

local function refresh()
    local q = string.lower(searchBox.Text):match("^%s*(.-)%s*$") or ""
    local searching = q ~= ""
    local matches = 0

    for _, r in ipairs(rows) do
        local visible

        if searching then
            visible = (not r.noSearch) and string.find(r.key, q, 1, true) ~= nil
            if visible then matches += 1 end
        else
            visible = r.tab == currentTab
        end

        r.frame.Visible = visible
    end

    noResults.Visible = searching and matches == 0

    for tab, t in pairs(tabButtons) do
        if tab == currentTab and not searching then
            t.grad.Color = ColorSequence.new(SEL_TOP, SEL_BOT)
        else
            t.grad.Color = ColorSequence.new(RED_TOP, RED_BOT)
        end
    end

    scroll.CanvasPosition = Vector2.zero
end

local function registerRow(frame, tab, key, noSearch)
    rowOrder += 1
    frame.LayoutOrder = rowOrder
    frame.Parent = scroll

    table.insert(rows, {
        frame = frame,
        tab = tab,
        key = string.lower(key or ""),
        noSearch = noSearch or false
    })
end

local function makeRow(height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, height)
    row.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    row.BackgroundTransparency = 0.45
    row.BorderSizePixel = 0
    applyCorner(row, 4)
    applyStroke(row, 2)
    return row
end

local function addToggleRow(tab, name, alias, onChange)
    local row = makeRow(46)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -96, 1, 0)
    Lang.bind(function() label.Text = "› " .. T(name) end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -8, 0.5, 0)
    btn.Size = UDim2.fromOffset(70, 32)
    styleText(btn, 20, true)
    applyCorner(btn, 5)
    applyStroke(btn, 3)
    local grad = applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = row

    local on = false

    local function set(value, silent)
        on = value and true or false
        btn.Text = on and "ON" or "OFF"
        grad.Color = on
            and ColorSequence.new(GREEN_TOP, GREEN_BOT)
            or ColorSequence.new(RED_TOP, RED_BOT)

        if not silent then
            local ok, err = pcall(onChange, on)
            if not ok then warn("[FortalezaHub] " .. tostring(err)) end
        end
    end

    btn.Activated:Connect(function()
        set(not on)
    end)

    set(false, true)
    registerRow(row, tab, name .. " " .. (alias or ""))
    return set
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
end

local function addSliderRow(tab, name, alias, minV, maxV, default, onChange, decimals)
    local row = makeRow(70)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 4)
    label.Size = UDim2.new(0.68, -10, 0, 28)
    Lang.bind(function() label.Text = "› " .. T(name) end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 20, true)
    label.Parent = row

    local valueLabel = Instance.new("TextLabel")
    valueLabel.BackgroundTransparency = 1
    valueLabel.AnchorPoint = Vector2.new(1, 0)
    valueLabel.Position = UDim2.new(1, -10, 0, 4)
    valueLabel.Size = UDim2.new(0.3, 0, 0, 28)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    styleText(valueLabel, 22, true)
    valueLabel.Parent = row

    local hit = Instance.new("TextButton")
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.BackgroundTransparency = 1
    hit.Position = UDim2.new(0, 14, 0, 36)
    hit.Size = UDim2.new(1, -28, 0, 28)
    hit.Parent = row

    local trackBar = Instance.new("Frame")
    trackBar.AnchorPoint = Vector2.new(0, 0.5)
    trackBar.Position = UDim2.new(0, 0, 0.5, 0)
    trackBar.Size = UDim2.new(1, 0, 0, 12)
    trackBar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    trackBar.BorderSizePixel = 0
    trackBar.ZIndex = 1
    applyCorner(trackBar, 4)
    applyStroke(trackBar, 2)
    trackBar.Parent = hit

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = WHITE
    fill.BorderSizePixel = 0
    fill.ZIndex = 2
    applyCorner(fill, 4)
    applyGradient(fill, GREEN_TOP, GREEN_BOT)
    fill.Parent = trackBar

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Size = UDim2.fromOffset(14, 26)
    knob.BackgroundColor3 = WHITE
    knob.BorderSizePixel = 0
    applyCorner(knob, 3)
    applyStroke(knob, 2)
    knob.ZIndex = 3
    knob.Parent = hit

    local value = default
    local dec = decimals or 0

    local function render()
        local a = (value - minV) / (maxV - minV)
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, 0, 0.5, 0)

        if dec > 0 then
            valueLabel.Text = string.format("%." .. dec .. "f", value)
        else
            valueLabel.Text = tostring(math.floor(value + 0.5))
        end
    end

    render()

    local function setFromX(x)
        local w = hit.AbsoluteSize.X
        if w <= 0 then return end

        local a = math.clamp((x - hit.AbsolutePosition.X) / w, 0, 1)
        local raw = minV + a * (maxV - minV)
        local nv

        if dec > 0 then
            local mult = 10 ^ dec
            nv = math.floor(raw * mult + 0.5) / mult
        else
            nv = math.floor(raw + 0.5)
        end

        if nv ~= value then
            value = nv
            render()
            local ok, err = pcall(onChange, value)
            if not ok then warn("[FortalezaHub] " .. tostring(err)) end
        end
    end

    local dragging = false

    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            scroll.ScrollingEnabled = false
            setFromX(input.Position.X)
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and isMove(input) then
            setFromX(input.Position.X)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and isPress(input) then
            dragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    registerRow(row, tab, name .. " " .. (alias or ""))
end

local function addPlaceholder(tab, heading)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, 150)
    row.BackgroundTransparency = 1

    local h = Instance.new("TextLabel")
    h.BackgroundTransparency = 1
    h.Position = UDim2.fromOffset(0, 18)
    h.Size = UDim2.new(1, 0, 0, 44)
    h.Text = heading
    styleText(h, 30, true)
    h.Parent = row

    local s = Instance.new("TextLabel")
    s.BackgroundTransparency = 1
    s.Position = UDim2.fromOffset(0, 72)
    s.Size = UDim2.new(1, 0, 0, 40)
    Lang.bind(function() s.Text = T("🚧 PRÓXIMAMENTE...") end)
    styleText(s, 24, true)
    s.Parent = row

    registerRow(row, tab, "", true)
end

----------------------------------------------------------------------
-- PESTAÑAS LATERALES
----------------------------------------------------------------------

local function selectTab(tab)
    currentTab = tab
    refresh()
end

local function addTabButton(tab, text, x, y)
    local btn, grad = makeRedButton(
        root,
        text,
        UDim2.fromOffset(108, 48),
        UDim2.fromOffset(x, y),
        22
    )

    btn.Name = "Tab_" .. tab
    Lang.bind(function() btn.Text = T(text) end)

    btn.Activated:Connect(function()
        searchBox.Text = ""
        selectTab(tab)
    end)

    tabButtons[tab] = {btn = btn, grad = grad}
    return btn
end

addTabButton("PVP", "⚔️ PVP", 0, 44)
addTabButton("UTILIDAD", "🛠️ UTILIDAD", 0, 100)
addTabButton("DISCORD", "💬 DISCORD", 452, -12)
addTabButton("ADMIN", "🔥 ADMIN ABUSE", 452, 44)
addTabButton("VIP", "👑 VIP", 452, 100)
addTabButton("CONFIG", "⚙️ CONFIGURACIÓN", 452, 156)

----------------------------------------------------------------------
-- ESP JUGADORES
----------------------------------------------------------------------

local ESP = {
    conn = nil,
    added = nil,
    removed = nil,
    entries = {},
    folder = nil,
    acc = 0
}

local function espIsEnemy(plr)
    if plr == LocalPlayer then return false end
    local myTeam = LocalPlayer.Team
    if myTeam and plr.Team == myTeam then return false end
    return true
end

local function espCreate(plr)
    if plr == LocalPlayer or ESP.entries[plr] or not ESP.folder then return end

    local hl = Instance.new("Highlight")
    hl.Name = "FH_ESP_Highlight"
    hl.FillColor = Color3.fromRGB(255, 40, 40)
    hl.FillTransparency = 0.65
    hl.OutlineColor = WHITE
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false
    hl.Parent = ESP.folder

    local bb = Instance.new("BillboardGui")
    bb.Name = "FH_ESP_Info"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(140, 56)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
    bb.Enabled = false
    bb.Parent = ESP.folder

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 20)
    styleText(nameLbl, 18, true)
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Position = UDim2.fromOffset(0, 20)
    distLbl.Size = UDim2.new(1, 0, 0, 16)
    styleText(distLbl, 14, true)
    distLbl.Parent = bb

    local bar = Instance.new("Frame")
    bar.Position = UDim2.fromOffset(8, 38)
    bar.Size = UDim2.new(1, -16, 0, 16)
    bar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    bar.BorderSizePixel = 0
    applyCorner(bar, 3)
    applyStroke(bar, 2)
    bar.Parent = bb

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(60, 230, 60)
    fill.BorderSizePixel = 0
    applyCorner(fill, 3)
    fill.Parent = bar

    local hpLbl = Instance.new("TextLabel")
    hpLbl.BackgroundTransparency = 1
    hpLbl.Size = UDim2.new(1, 0, 1, 0)
    hpLbl.ZIndex = 2
    styleText(hpLbl, 12, true)
    hpLbl.Parent = bar

    ESP.entries[plr] = {
        hl = hl,
        bb = bb,
        name = nameLbl,
        dist = distLbl,
        fill = fill,
        hp = hpLbl
    }
end

local function espRemove(plr)
    local e = ESP.entries[plr]
    if not e then return end
    ESP.entries[plr] = nil
    pcall(function() e.hl:Destroy() end)
    pcall(function() e.bb:Destroy() end)
end

local function espUpdate()
    local cam = workspace.CurrentCamera
    local myRoot = getRoot()
    local origin = myRoot and myRoot.Position or (cam and cam.CFrame.Position)

    for plr, e in pairs(ESP.entries) do
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if origin and char and hum and hrp and hum.Health > 0 and espIsEnemy(plr) then
            if e.hl.Adornee ~= char then e.hl.Adornee = char end
            if e.bb.Adornee ~= hrp then e.bb.Adornee = hrp end

            e.hl.Enabled = true
            e.bb.Enabled = true

            local dist = (hrp.Position - origin).Magnitude
            local maxHp = math.max(hum.MaxHealth, 1)
            local frac = math.clamp(hum.Health / maxHp, 0, 1)

            e.name.Text = plr.DisplayName
            e.dist.Text = string.format("%d studs", math.floor(dist + 0.5))
            e.fill.Size = UDim2.new(frac, 0, 1, 0)
            e.fill.BackgroundColor3 =
                Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 230, 60), frac)
            e.hp.Text = string.format(
                "%d/%d",
                math.floor(hum.Health + 0.5),
                math.floor(maxHp + 0.5)
            )
        else
            e.hl.Enabled = false
            e.bb.Enabled = false
        end
    end
end

function ESP.start()
    if ESP.conn then return end

    ESP.folder = Instance.new("Folder")
    ESP.folder.Name = "FH_ESP"
    ESP.folder.Parent = gui

    for _, plr in ipairs(Players:GetPlayers()) do
        espCreate(plr)
    end

    ESP.added = Players.PlayerAdded:Connect(espCreate)
    ESP.removed = Players.PlayerRemoving:Connect(espRemove)

    ESP.acc = 0
    ESP.conn = RunService.Heartbeat:Connect(function(dt)
        ESP.acc += dt
        if ESP.acc < 0.1 then return end
        ESP.acc = 0
        pcall(espUpdate)
    end)
end

function ESP.stop()
    if ESP.conn then ESP.conn:Disconnect() ESP.conn = nil end
    if ESP.added then ESP.added:Disconnect() ESP.added = nil end
    if ESP.removed then ESP.removed:Disconnect() ESP.removed = nil end

    for plr in pairs(ESP.entries) do
        espRemove(plr)
    end

    if ESP.folder then
        ESP.folder:Destroy()
        ESP.folder = nil
    end
end

----------------------------------------------------------------------
-- ESP PETS
----------------------------------------------------------------------

local rarityNames = {
    {key = "comun", label = "Común"},
    {key = "poco comun", label = "Poco común"},
    {key = "rara", label = "Rara"},
    {key = "epica", label = "Épica"},
    {key = "legendaria", label = "Legendaria"},
    {key = "mitica", label = "Mítica"},
    {key = "secreto", label = "Secreto"},
    {key = "divino", label = "Divino"},
}

local ESPPets = {
    conn = nil,
    entries = {},
    folder = nil,
    acc = 0,
    scanAcc = 0,
    onlyShop = false,
    filters = {
        ["comun"] = true,
        ["poco comun"] = true,
        ["rara"] = true,
        ["epica"] = true,
        ["legendaria"] = true,
        ["mitica"] = true,
        ["secreto"] = true,
        ["divino"] = true,
    }
}

local RARITY_WORDS = {
    {" poco comun ", "poco comun"},
    {" uncommon ", "poco comun"},
    {" legendaria ", "legendaria"},
    {" legendario ", "legendaria"},
    {" legendary ", "legendaria"},
    {" secreto ", "secreto"},
    {" secreta ", "secreto"},
    {" secret ", "secreto"},
    {" divino ", "divino"},
    {" divina ", "divino"},
    {" divine ", "divino"},
    {" mitica ", "mitica"},
    {" mitico ", "mitica"},
    {" mythic ", "mitica"},
    {" epica ", "epica"},
    {" epico ", "epica"},
    {" epic ", "epica"},
    {" rara ", "rara"},
    {" raro ", "rara"},
    {" rare ", "rara"},
    {" comun ", "comun"},
    {" common ", "comun"},
}

local function normalizeRarity(value)
    if type(value) ~= "string" then return nil end

    local len = #value
    if len == 0 or len > 60 then return nil end

    local s = value
    s = s:gsub("Á", "A"):gsub("É", "E"):gsub("Í", "I")
    s = s:gsub("Ó", "O"):gsub("Ú", "U"):gsub("Ü", "U")
    s = string.lower(s)
    s = s:gsub("á", "a"):gsub("é", "e"):gsub("í", "i")
    s = s:gsub("ó", "o"):gsub("ú", "u"):gsub("ü", "u")
    s = s:gsub("[^%a]", " ")

    local collapsed = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    s = " " .. collapsed .. " "

    for _, pair in ipairs(RARITY_WORDS) do
        if s:find(pair[1], 1, true) then
            return pair[2]
        end
    end

    return nil
end

local rarityCache = setmetatable({}, {__mode = "k"})

local function espPetsGetRarity(model)
    if not model then return nil end

    local cached = rarityCache[model]
    if cached then return cached end

    local function inspectInstance(obj)
        local ok, attributes = pcall(function()
            return obj:GetAttributes()
        end)

        if ok and type(attributes) == "table" then
            for key, value in pairs(attributes) do
                local found = normalizeRarity(tostring(key))
                    or normalizeRarity(tostring(value))
                if found then return found end
            end
        end

        if obj:IsA("StringValue") then
            local found = normalizeRarity(obj.Value)
            if found then return found end
        end

        if obj:IsA("TextLabel") or obj:IsA("TextButton")
            or obj:IsA("TextBox") then
            local found = normalizeRarity(obj.Text)
            if found then return found end
        end

        return nil
    end

    local result = inspectInstance(model)

    if not result then
        for _, item in ipairs(model:GetDescendants()) do
            result = inspectInstance(item)
            if result then break end
        end
    end

    if result then
        rarityCache[model] = result
    end

    return result
end

local function espPetsGetModel(prompt)
    local current = prompt.Parent

    while current and current ~= workspace do
        if current:IsA("Model") then
            if not Players:GetPlayerFromCharacter(current) then
                return current
            end
        end
        current = current.Parent
    end

    return nil
end

local function espPetsGetPart(model)
    if not model then return nil end

    if model.PrimaryPart then
        return model.PrimaryPart
    end

    local rootPart = model:FindFirstChild("HumanoidRootPart", true)
    if rootPart and rootPart:IsA("BasePart") then
        return rootPart
    end

    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("BasePart") then
            return item
        end
    end

    return nil
end

----------------------------------------------------------------------
-- DETECCIÓN DE MASCOTAS
----------------------------------------------------------------------

local PET_NAME_BLACKLIST = {}

for _, word in ipairs({
    "base", "bases", "shop", "tienda", "sign", "cartel", "calendar",
    "calendario", "button", "boton", "door", "puerta", "portal", "spawn",
    "teleport", "index", "indice", "trade", "rebirth", "renacer",
    "machine", "maquina", "conveyor", "cinta", "pad",
    "design", "diseno", "dise", "belt", "track", "lane", "runway",
    "floor", "suelo", "platform", "plataforma", "stairs", "escalera",
}) do
    PET_NAME_BLACKLIST[word] = true
end

local PET_MAX_SIZE = 80

local function isBlacklistedName(name)
    local s = tostring(name)
    s = s:gsub("(%l)(%u)", "%1 %2")
    s = s:gsub("[_%-%.%d]", " ")
    s = string.lower(s)

    for word in s:gmatch("%a+") do
        if PET_NAME_BLACKLIST[word] then
            return true
        end
    end

    return false
end

local function isPetModel(model, myChar)
    if not model or not model.Parent then return false end
    if Players:GetPlayerFromCharacter(model) then return false end
    if myChar and model:IsDescendantOf(myChar) then return false end
    if isBlacklistedName(model.Name) then return false end
    if not espPetsGetRarity(model) then return false end
    if not espPetsGetPart(model) then return false end

    local ok, size = pcall(function()
        return model:GetExtentsSize()
    end)

    if ok and size.Magnitude > PET_MAX_SIZE then return false end

    return true
end

local function petsDiscover()
    local myChar = getChar()
    local candidates = {}

    local function addFrom(instance)
        local model = espPetsGetModel(instance)
        if model then candidates[model] = true end
    end

    for _, item in ipairs(workspace:GetDescendants()) do
        local className = item.ClassName

        if className == "ProximityPrompt" then
            addFrom(item)
        elseif className == "TextLabel" then
            if normalizeRarity(item.Text) then addFrom(item) end
        elseif className == "StringValue" then
            if normalizeRarity(item.Value) then addFrom(item) end
        elseif className == "Model" then
            local ok, attributes = pcall(function()
                return item:GetAttributes()
            end)

            if ok and type(attributes) == "table" then
                for key, value in pairs(attributes) do
                    if normalizeRarity(tostring(key))
                        or (type(value) == "string" and normalizeRarity(value)) then
                        candidates[item] = true
                        break
                    end
                end
            end
        end
    end

    local result = {}

    for model in pairs(candidates) do
        if isPetModel(model, myChar) then
            result[model] = true
        end
    end

    local function signature(model)
        local sig = ""
        if model:FindFirstChildWhichIsA("Humanoid", true) then sig = sig .. "H" end
        if model:FindFirstChildWhichIsA("AnimationController", true) then sig = sig .. "A" end
        return sig
    end

    local sigs = {}
    local containers = {}

    for model in pairs(result) do
        sigs[signature(model)] = true

        local parent = model.Parent
        if parent and parent ~= workspace
            and (parent:IsA("Folder") or parent:IsA("Model"))
            and not Players:GetPlayerFromCharacter(parent) then
            containers[parent] = true
        end
    end

    for container in pairs(containers) do
        if not result[container] then
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Model") and not result[child]
                    and not isBlacklistedName(child.Name)
                    and not Players:GetPlayerFromCharacter(child)
                    and not (myChar and child:IsDescendantOf(myChar))
                    and sigs[signature(child)]
                    and espPetsGetPart(child) then
                    local ok, size = pcall(function()
                        return child:GetExtentsSize()
                    end)

                    if ok and size.Magnitude <= PET_MAX_SIZE then
                        result[child] = true
                    end
                end
            end
        end
    end

    for model in pairs(result) do
        local parent = model.Parent

        while parent do
            if result[parent] then
                result[model] = nil
                break
            end
            parent = parent.Parent
        end
    end

    return result
end

----------------------------------------------------------------------
-- TP PETS: filtro de comprables
----------------------------------------------------------------------

local TP_BASE_WORDS = {
    base = true, bases = true, plot = true, plots = true,
    slot = true, slots = true, home = true, casa = true,
}

local TP_OWNER_KEYS = {
    owner = true, ownerid = true, ownername = true, userid = true, player = true,
}

local TP_PROMPT_BUY = {
    "compr", "buy", "purchase", "adquir",
}
local TP_PROMPT_STEAL = {
    "robar", "steal", "coger", "recog", "take", "grab",
    "collect", "saquear", "loot", "pillar", "hurtar",
}

local function tpPromptText(prompt)
    local a = string.lower(prompt.ActionText or "")
    local o = string.lower(prompt.ObjectText or "")
    local s = a .. " " .. o
    s = s:gsub("á","a"):gsub("é","e"):gsub("í","i")
    s = s:gsub("ó","o"):gsub("ú","u"):gsub("ü","u")
    return s
end

local function tpPromptKind(model)
    local steal = false
    local buy = false

    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("ProximityPrompt") then
            local t = tpPromptText(item)

            for _, w in ipairs(TP_PROMPT_BUY) do
                if t:find(w, 1, true) then buy = true break end
            end
            for _, w in ipairs(TP_PROMPT_STEAL) do
                if t:find(w, 1, true) then steal = true break end
            end
        end
    end

    if steal then return "steal" end
    if buy then return "buy" end
    return nil
end

local function tpIsShopPet(model)
    local current = model.Parent

    while current and current ~= workspace do
        local s = tostring(current.Name)
        s = s:gsub("(%l)(%u)", "%1 %2")
        s = s:gsub("[_%-%.%d]", " ")
        s = string.lower(s)

        for word in s:gmatch("%a+") do
            if TP_BASE_WORDS[word] then return false end
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if current.Name == plr.Name then return false end
        end

        local ok, attributes = pcall(function()
            return current:GetAttributes()
        end)

        if ok and type(attributes) == "table" then
            for key in pairs(attributes) do
                if TP_OWNER_KEYS[string.lower(tostring(key))] then
                    return false
                end
            end
        end

        current = current.Parent
    end

    return tpPromptKind(model) == "buy"
end

----------------------------------------------------------------------
-- ESP PETS: create/remove/scan/update
----------------------------------------------------------------------

local function espPetsIsAllowed(model)
    if ESPPets.onlyShop and not tpIsShopPet(model) then
        return false
    end

    local rarity = espPetsGetRarity(model)

    if rarity then
        return ESPPets.filters[rarity] == true
    end

    for _, info in ipairs(rarityNames) do
        if not ESPPets.filters[info.key] then
            return false
        end
    end

    return true
end

local function espPetsCreate(model, prompt)
    if not ESPPets.folder or ESPPets.entries[model] then return end

    local part = espPetsGetPart(model)
    if not part then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = "FH_ESP_Pet"
    bb.Adornee = part
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(170, 48)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    bb.Enabled = true
    bb.Parent = ESPPets.folder

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 24)
    nameLbl.Text = "🐾 " .. model.Name
    styleText(nameLbl, 18, true)
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Position = UDim2.fromOffset(0, 24)
    distLbl.Size = UDim2.new(1, 0, 0, 20)
    distLbl.Text = "Calculando..."
    styleText(distLbl, 15, true)
    distLbl.Parent = bb

    ESPPets.entries[model] = {
        gui = bb,
        name = nameLbl,
        dist = distLbl,
        prompt = prompt,
        part = part
    }
end

local function espPetsRemove(model)
    local entry = ESPPets.entries[model]
    if not entry then return end

    ESPPets.entries[model] = nil
    pcall(function() entry.gui:Destroy() end)
end

local function espPetsScan()
    if not ESPPets.folder then return end

    local found = petsDiscover()

    for model in pairs(found) do
        if not ESPPets.entries[model] and espPetsIsAllowed(model) then
            espPetsCreate(model, nil)
        end
    end

    for model in pairs(ESPPets.entries) do
        if not found[model] or not model.Parent or not espPetsIsAllowed(model) then
            espPetsRemove(model)
        end
    end
end

local function espPetsUpdate()
    local myRoot = getRoot()
    if not myRoot then return end

    for model, entry in pairs(ESPPets.entries) do
        if not model.Parent or not espPetsIsAllowed(model) then
            espPetsRemove(model)
        else
            local part = espPetsGetPart(model)

            if not part then
                espPetsRemove(model)
            else
                if entry.part ~= part then
                    entry.part = part
                    entry.gui.Adornee = part
                end

                local distance = (part.Position - myRoot.Position).Magnitude
                entry.name.Text = "🐾 " .. model.Name
                entry.dist.Text = string.format(
                    "%d studs",
                    math.floor(distance + 0.5)
                )
            end
        end
    end
end

function ESPPets.start()
    if ESPPets.conn then return end

    ESPPets.folder = Instance.new("Folder")
    ESPPets.folder.Name = "FH_ESP_Pets"
    ESPPets.folder.Parent = gui

    ESPPets.scanAcc = 0
    ESPPets.acc = 0

    ESPPets.conn = RunService.Heartbeat:Connect(function(dt)
        ESPPets.acc += dt
        ESPPets.scanAcc += dt

        if ESPPets.scanAcc >= 2 then
            ESPPets.scanAcc = 0
            pcall(espPetsScan)
        end

        if ESPPets.acc >= 0.1 then
            ESPPets.acc = 0
            pcall(espPetsUpdate)
        end
    end)

    pcall(espPetsScan)
end

function ESPPets.stop()
    if ESPPets.conn then
        ESPPets.conn:Disconnect()
        ESPPets.conn = nil
    end

    for model in pairs(ESPPets.entries) do
        espPetsRemove(model)
    end

    if ESPPets.folder then
        ESPPets.folder:Destroy()
        ESPPets.folder = nil
    end
end

----------------------------------------------------------------------
-- SELECTOR DE RAREZAS ESP PETS
----------------------------------------------------------------------

local function addESPPetsRow()
    local row = makeRow(46)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -170, 0, 44)
    label.Text = "› ESP Pets"
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = row

    local expandBtn = Instance.new("TextButton")
    expandBtn.AutoButtonColor = false
    expandBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
    expandBtn.BorderSizePixel = 0
    expandBtn.AnchorPoint = Vector2.new(1, 0.5)
    expandBtn.Position = UDim2.new(1, -84, 0, 23)
    expandBtn.Size = UDim2.fromOffset(34, 30)
    expandBtn.Text = "▼"
    styleText(expandBtn, 17, true)
    applyCorner(expandBtn, 5)
    applyStroke(expandBtn, 2)
    expandBtn.Parent = row

    local toggle = Instance.new("TextButton")
    toggle.AutoButtonColor = false
    toggle.BackgroundColor3 = WHITE
    toggle.BorderSizePixel = 0
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, -8, 0, 23)
    toggle.Size = UDim2.fromOffset(68, 32)
    toggle.Text = "OFF"
    styleText(toggle, 20, true)
    applyCorner(toggle, 5)
    applyStroke(toggle, 3)
    local toggleGrad = applyGradient(toggle, RED_TOP, RED_BOT)
    toggle.Parent = row

    local filterPanel = Instance.new("Frame")
    filterPanel.Name = "RarityFilters"
    filterPanel.Position = UDim2.fromOffset(8, 49)
    filterPanel.Size = UDim2.new(1, -16, 0, 126)
    filterPanel.BackgroundColor3 = Color3.fromRGB(24, 24, 29)
    filterPanel.BorderSizePixel = 0
    filterPanel.Visible = false
    filterPanel.Parent = row
    applyCorner(filterPanel, 5)
    applyStroke(filterPanel, 2, Color3.fromRGB(120, 25, 25))

    local filterButtons = {}

    local function renderFilter(info)
        local data = filterButtons[info.key]
        local enabled = ESPPets.filters[info.key]

        data.button.Text = (enabled and "✓ " or "○ ") .. T(info.label)

        if enabled then
            data.grad.Color = ColorSequence.new(
                Color3.fromRGB(80, 170, 75),
                Color3.fromRGB(25, 90, 35)
            )
        else
            data.grad.Color = ColorSequence.new(
                Color3.fromRGB(75, 75, 80),
                Color3.fromRGB(35, 35, 40)
            )
        end
    end

    for i, info in ipairs(rarityNames) do
        local col = (i - 1) % 2
        local line = math.floor((i - 1) / 2)

        local button = Instance.new("TextButton")
        button.AutoButtonColor = false
        button.BackgroundColor3 = WHITE
        button.BorderSizePixel = 0
        button.Position = UDim2.fromOffset(6 + col * 145, 5 + line * 21)
        button.Size = UDim2.fromOffset(137, 19)
        button.Text = ""
        button.TextWrapped = true
        styleText(button, 13, true)
        applyCorner(button, 4)
        applyStroke(button, 1)
        local grad = applyGradient(button, GREEN_TOP, GREEN_BOT)
        button.Parent = filterPanel

        filterButtons[info.key] = {
            button = button,
            grad = grad
        }

        button.Activated:Connect(function()
            ESPPets.filters[info.key] = not ESPPets.filters[info.key]
            renderFilter(info)

            if State.espPetsOn then
                pcall(espPetsScan)
                pcall(espPetsUpdate)
            end
        end)

        Lang.bind(function() renderFilter(info) end)
    end

    local shopToggle = Instance.new("TextButton")
    shopToggle.AutoButtonColor = false
    shopToggle.BackgroundColor3 = WHITE
    shopToggle.BorderSizePixel = 0
    shopToggle.Position = UDim2.fromOffset(6, 93)
    shopToggle.Size = UDim2.new(1, -12, 0, 26)
    shopToggle.Text = "○ Solo comprables"
    styleText(shopToggle, 14, true)
    applyCorner(shopToggle, 4)
    applyStroke(shopToggle, 2)
    local shopGrad = applyGradient(
        shopToggle,
        Color3.fromRGB(75, 75, 80),
        Color3.fromRGB(35, 35, 40)
    )
    shopToggle.Parent = filterPanel

    shopToggle.Activated:Connect(function()
        ESPPets.onlyShop = not ESPPets.onlyShop
        shopToggle.Text = (ESPPets.onlyShop and "✓ " or "○ ") .. "Solo comprables"
        shopGrad.Color = ESPPets.onlyShop
            and ColorSequence.new(Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35))
            or ColorSequence.new(Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40))

        if State.espPetsOn then
            pcall(espPetsScan)
            pcall(espPetsUpdate)
        end
    end)

    local expanded = false

    expandBtn.Activated:Connect(function()
        expanded = not expanded
        filterPanel.Visible = expanded
        row.Size = UDim2.new(1, -10, 0, expanded and 182 or 46)
        expandBtn.Text = expanded and "▲" or "▼"
    end)

    local on = false

    local function set(value)
        on = value and true or false
        toggle.Text = on and "ON" or "OFF"

        toggleGrad.Color = on
            and ColorSequence.new(GREEN_TOP, GREEN_BOT)
            or ColorSequence.new(RED_TOP, RED_BOT)

        State.espPetsOn = on

        if on then
            ESPPets.start()
        else
            ESPPets.stop()
        end
    end

    toggle.Activated:Connect(function()
        set(not on)
    end)

    registerRow(
        row,
        "UTILIDAD",
        "ESP Pets mascotas animales rareza comun poco comun rara epica legendaria mitica secreto divino pets common uncommon rare epic legendary mythic secret divine"
    )
end

----------------------------------------------------------------------
-- TP PETS UI
----------------------------------------------------------------------

local TP_VARIANTS = {
    normal = {
        label = "NORMAL",
        order = 1,
        top = Color3.fromRGB(150, 150, 160),
        bot = Color3.fromRGB(70, 70, 80)
    },
    oro = {
        label = "ORO",
        order = 2,
        top = Color3.fromRGB(255, 225, 90),
        bot = Color3.fromRGB(190, 120, 0)
    },
    diamante = {
        label = "DIAMANTE",
        order = 3,
        top = Color3.fromRGB(140, 240, 255),
        bot = Color3.fromRGB(20, 130, 200)
    },
}

local VARIANT_EXACT = {
    ["normal"] = "normal",
    ["gold"] = "oro",
    ["golden"] = "oro",
    ["oro"] = "oro",
    ["dorado"] = "oro",
    ["dorada"] = "oro",
    ["diamond"] = "diamante",
    ["diamante"] = "diamante",
}

local RARITY_LABEL = {}
for _, info in ipairs(rarityNames) do
    RARITY_LABEL[info.key] = info.label
end

local function variantExact(value)
    if type(value) ~= "string" then return nil end

    local s = string.lower(value)
    s = s:gsub("^%s+", "")
    s = s:gsub("%s+$", "")

    return VARIANT_EXACT[s]
end

local function variantFromName(name)
    local s = tostring(name)
    s = s:gsub("(%l)(%u)", "%1 %2")
    s = s:gsub("[_%-%.]", " ")
    s = string.lower(s)

    local diamondWords = {"diamond", "diamante"}
    local goldWords = {"golden", "gold", "dorado", "dorada", "oro"}

    for _, w in ipairs(diamondWords) do
        if s:find("%f[%a]" .. w .. "%f[%A]") then return "diamante" end
    end

    for _, w in ipairs(goldWords) do
        if s:find("%f[%a]" .. w .. "%f[%A]") then return "oro" end
    end

    return nil
end

local function tpInspectVariant(obj)
    local ok, attributes = pcall(function()
        return obj:GetAttributes()
    end)

    if ok and type(attributes) == "table" then
        for key, value in pairs(attributes) do
            if type(value) == "string" then
                local found = variantExact(value)
                if found then return found end
            elseif value == true then
                local found = variantExact(tostring(key))
                if found then return found end
            end
        end
    end

    if obj:IsA("StringValue") then
        return variantExact(obj.Value)
    end

    if obj:IsA("BoolValue") and obj.Value then
        return variantExact(obj.Name)
    end

    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        return variantExact(obj.Text)
    end

    return nil
end

local function tpGetVariant(model)
    local fromName = variantFromName(model.Name)
    if fromName then return fromName end

    local direct = tpInspectVariant(model)
    if direct then return direct end

    for _, item in ipairs(model:GetDescendants()) do
        local found = tpInspectVariant(item)
        if found then return found end
    end

    return "normal"
end

local function tpCollect()
    local myRoot = getRoot()
    local origin = myRoot and myRoot.Position

    local models = petsDiscover()
    local list = {}

    for model in pairs(models) do
        local part = tpIsShopPet(model) and espPetsGetPart(model)

        if part then
            local rarityKey = espPetsGetRarity(model)

            table.insert(list, {
                model = model,
                name = model.Name,
                rarityKey = rarityKey,
                variant = tpGetVariant(model),
                rarity = rarityKey and RARITY_LABEL[rarityKey] or nil,
                dist = origin and (part.Position - origin).Magnitude or 0,
            })
        end
    end

    table.sort(list, function(a, b)
        local an, bn = string.lower(a.name), string.lower(b.name)
        if an ~= bn then return an < bn end

        local ao = TP_VARIANTS[a.variant].order
        local bo = TP_VARIANTS[b.variant].order
        if ao ~= bo then return ao < bo end

        return a.dist < b.dist
    end)

    local totals, counters = {}, {}

    for _, e in ipairs(list) do
        local k = string.lower(e.name) .. "|" .. e.variant
        totals[k] = (totals[k] or 0) + 1
    end

    for _, e in ipairs(list) do
        local k = string.lower(e.name) .. "|" .. e.variant
        counters[k] = (counters[k] or 0) + 1
        e.number = totals[k] > 1 and counters[k] or nil
    end

    return list
end

local TPFilters = {}
for _, info in ipairs(rarityNames) do
    TPFilters[info.key] = true
end

local function tpPasses(e)
    if e.rarityKey then
        return TPFilters[e.rarityKey] == true
    end

    for _, info in ipairs(rarityNames) do
        if not TPFilters[info.key] then return false end
    end

    return true
end

local function tpBuildEntry(parent, e, order, onClick)
    local variant = TP_VARIANTS[e.variant]

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 54)
    btn.Text = ""
    btn.LayoutOrder = order
    applyCorner(btn, 5)
    applyStroke(btn, 3)
    applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = parent

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.fromOffset(10, 3)
    nameLbl.Size = UDim2.new(1, -104, 0, 28)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Text = e.name .. (e.number and ("  #" .. e.number) or "")
    styleText(nameLbl, 20, true)
    nameLbl.Parent = btn

    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.Position = UDim2.fromOffset(10, 31)
    infoLbl.Size = UDim2.new(1, -104, 0, 18)
    infoLbl.TextXAlignment = Enum.TextXAlignment.Left
    infoLbl.Text = string.format(
        "%s · %d studs",
        T(e.rarity or "Rareza ?"),
        math.floor(e.dist + 0.5)
    )
    styleText(infoLbl, 14, true)
    infoLbl.Parent = btn

    local badge = Instance.new("Frame")
    badge.AnchorPoint = Vector2.new(1, 0.5)
    badge.Position = UDim2.new(1, -8, 0.5, 0)
    badge.Size = UDim2.fromOffset(86, 28)
    badge.BackgroundColor3 = WHITE
    badge.BorderSizePixel = 0
    applyCorner(badge, 4)
    applyStroke(badge, 2)
    applyGradient(badge, variant.top, variant.bot)
    badge.Parent = btn

    local badgeLbl = Instance.new("TextLabel")
    badgeLbl.BackgroundTransparency = 1
    badgeLbl.Size = UDim2.new(1, 0, 1, 0)
    badgeLbl.Text = T(variant.label)
    styleText(badgeLbl, 15, true)
    badgeLbl.Parent = badge

    btn.Activated:Connect(onClick)
end

local function addTPPetsRow()
    local box = Instance.new("Frame")
    box.Name = "TPPets"
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Size = UDim2.new(1, -10, 0, 0)
    box.AutomaticSize = Enum.AutomaticSize.Y

    local boxLayout = Instance.new("UIListLayout")
    boxLayout.Padding = UDim.new(0, 6)
    boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
    boxLayout.Parent = box

    local header = makeRow(46)
    header.Size = UDim2.new(1, 0, 0, 46)
    header.LayoutOrder = 1
    header.Parent = box

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -160, 1, 0)
    label.Text = "› TP Pets"
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = header

    local searchBtn = makeRedButton(
        header,
        "BUSCAR",
        UDim2.fromOffset(100, 32),
        UDim2.new(1, -8, 0.5, 0),
        18
    )
    searchBtn.AnchorPoint = Vector2.new(1, 0.5)
    Lang.bind(function() searchBtn.Text = T("BUSCAR") end)

    local expandBtn = Instance.new("TextButton")
    expandBtn.AutoButtonColor = false
    expandBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
    expandBtn.BorderSizePixel = 0
    expandBtn.AnchorPoint = Vector2.new(1, 0.5)
    expandBtn.Position = UDim2.new(1, -114, 0.5, 0)
    expandBtn.Size = UDim2.fromOffset(34, 30)
    expandBtn.Text = "▼"
    styleText(expandBtn, 17, true)
    applyCorner(expandBtn, 5)
    applyStroke(expandBtn, 2)
    expandBtn.Parent = header

    local filterPanel = Instance.new("Frame")
    filterPanel.Name = "RarityFilters"
    filterPanel.Size = UDim2.new(1, 0, 0, 92)
    filterPanel.BackgroundColor3 = Color3.fromRGB(24, 24, 29)
    filterPanel.BorderSizePixel = 0
    filterPanel.Visible = false
    filterPanel.LayoutOrder = 2
    filterPanel.Parent = box
    applyCorner(filterPanel, 5)
    applyStroke(filterPanel, 2, Color3.fromRGB(120, 25, 25))

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Size = UDim2.new(1, 0, 0, 24)
    status.LayoutOrder = 3
    status.TextWrapped = true
    styleText(status, 15, true)
    status.Parent = box

    local statusFn

    local function setStatus(fn)
        statusFn = fn
        status.Text = fn()
    end

    setStatus(function()
        return T("Pulsa BUSCAR para ver las mascotas del mapa")
    end)

    local list = Instance.new("Frame")
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.Size = UDim2.new(1, 0, 0, 0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.LayoutOrder = 4
    list.Parent = box

    local listLayoutInner = Instance.new("UIListLayout")
    listLayoutInner.Padding = UDim.new(0, 6)
    listLayoutInner.SortOrder = Enum.SortOrder.LayoutOrder
    listLayoutInner.Parent = list

    local function clearList()
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiButton") then
                child:Destroy()
            end
        end
    end

    local function teleportTo(e)
        local part = e.model.Parent and espPetsGetPart(e.model)
        local myRoot = getRoot()

        if not part then
            setStatus(function() return T("⚠ Esa mascota ya no está. Pulsa BUSCAR.") end)
            return
        end

        if not myRoot then
            setStatus(function() return T("⚠ Tu personaje no está disponible.") end)
            return
        end

        local rotation = myRoot.CFrame - myRoot.CFrame.Position
        myRoot.AssemblyLinearVelocity = Vector3.zero
        myRoot.CFrame = CFrame.new(part.Position + Vector3.new(0, 4, 0)) * rotation

        setStatus(function()
            return T("✓ Teletransportado a ") .. e.name
                .. (e.number and (" #" .. e.number) or "")
                .. " (" .. T(TP_VARIANTS[e.variant].label) .. ")"
        end)
    end

    local lastList = nil

    local function render()
        clearList()

        if not lastList then return end

        local shown = {}

        for _, e in ipairs(lastList) do
            if tpPasses(e) then
                table.insert(shown, e)
            end
        end

        if #lastList == 0 then
            setStatus(function() return T("No se ha encontrado ninguna mascota ahora mismo") end)
            return
        end

        if #shown == 0 then
            local total = #lastList
            setStatus(function()
                return string.format(
                    T("Ninguna mascota con esos filtros (hay %d en total)"),
                    total
                )
            end)
            return
        end

        local count, total = #shown, #lastList
        setStatus(function()
            return string.format(
                T("%d de %d mascotas · toca una para ir"),
                count,
                total
            )
        end)

        for i, e in ipairs(shown) do
            tpBuildEntry(list, e, i, function()
                teleportTo(e)
            end)
        end
    end

    local function scan()
        setStatus(function() return T("Buscando...") end)
        task.wait()

        local ok, result = pcall(tpCollect)

        if not ok then
            clearList()
            lastList = nil
            setStatus(function() return T("⚠ Error al buscar mascotas") end)
            warn("[FortalezaHub] " .. tostring(result))
            return
        end

        lastList = result
        render()
    end

    local filterButtons = {}

    local function renderFilter(info)
        local data = filterButtons[info.key]
        local enabled = TPFilters[info.key]

        data.button.Text = (enabled and "✓ " or "○ ") .. T(info.label)

        if enabled then
            data.grad.Color = ColorSequence.new(
                Color3.fromRGB(80, 170, 75),
                Color3.fromRGB(25, 90, 35)
            )
        else
            data.grad.Color = ColorSequence.new(
                Color3.fromRGB(75, 75, 80),
                Color3.fromRGB(35, 35, 40)
            )
        end
    end

    for i, info in ipairs(rarityNames) do
        local col = (i - 1) % 2
        local line = math.floor((i - 1) / 2)

        local button = Instance.new("TextButton")
        button.AutoButtonColor = false
        button.BackgroundColor3 = WHITE
        button.BorderSizePixel = 0
        button.Position = UDim2.fromOffset(6 + col * 145, 5 + line * 21)
        button.Size = UDim2.fromOffset(137, 19)
        button.Text = ""
        button.TextWrapped = true
        styleText(button, 13, true)
        applyCorner(button, 4)
        applyStroke(button, 1)
        local grad = applyGradient(button, GREEN_TOP, GREEN_BOT)
        button.Parent = filterPanel

        filterButtons[info.key] = {button = button, grad = grad}

        button.Activated:Connect(function()
            TPFilters[info.key] = not TPFilters[info.key]
            renderFilter(info)
            render()
        end)

        Lang.bind(function() renderFilter(info) end)
    end

    local expanded = false

    expandBtn.Activated:Connect(function()
        expanded = not expanded
        filterPanel.Visible = expanded
        expandBtn.Text = expanded and "▲" or "▼"
    end)

    searchBtn.Activated:Connect(scan)

    Lang.bind(function()
        local keep = statusFn
        render()
        setStatus(keep)
    end)

    registerRow(box, "ADMIN", "TP Pets teletransporte teleport mascotas animales oro diamante normal rareza filtro comun poco comun rara epica legendaria mitica secreto divino pets rarity filter common uncommon rare epic legendary mythic secret divine gold diamond")
end

----------------------------------------------------------------------
-- ALL TRADE (VIP)
----------------------------------------------------------------------

local AllTrade = {
    token = 0,
    active = false,
    hookConnections = {},
}

-- Buscar todos los RemoteEvents/RemoteFunctions relacionados con trade
local function findTradeRemotes()
    local found = {}
    for _, d in ipairs(game:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            local name = string.lower(d.Name)
            if name:find("trade") or name:find("accept")
                or name:find("confirm") or name:find("offer")
                or name:find("intercamb") then
                table.insert(found, d)
            end
        end
    end
    return found
end

-- Hookear todos los remotes de trade para loggear lo que se envía
local function hookTradeRemotes()
    local remotes = findTradeRemotes()
    print("[AllTrade] Remotes encontrados: " .. #remotes)

    for _, remote in ipairs(remotes) do
        print("[AllTrade]   - " .. remote:GetFullName() .. " (" .. remote.ClassName .. ")")

        -- Hook OnClientEvent
        if remote:IsA("RemoteEvent") then
            local conn = remote.OnClientEvent:Connect(function(...)
                local args = {...}
                local argStr = ""
                for i, v in ipairs(args) do
                    argStr = argStr .. tostring(v) .. (i < #args and ", " or "")
                end
                print("[AllTrade] ONCLIENT " .. remote.Name .. " -> " .. argStr)
            end)
            table.insert(AllTrade.hookConnections, conn)
        end
    end

    -- Buscar el RemoteEvent de FireServer del jugador
    -- Estrategia: hookear el FireServer de todos los remotes de trade
    -- para bloquear el nuestro cuando aceptemos
    for _, remote in ipairs(remotes) do
        if remote:IsA("RemoteEvent") then
            local name = string.lower(remote.Name)
            if name:find("accept") or name:find("confirm") then
                -- Hookear FireServer para bloquear nuestro accept
                -- ⚠️ Esto es el corazón del "trade scam"
                local originalFire = remote.FireServer

                remote.FireServer = function(self, ...)
                    -- Si AllTrade está activo, NO enviamos el accept al servidor
                    if State.allTradeOn then
                        print("[AllTrade] FireServer BLOQUEADO en " .. remote.Name)
                        return
                    end
                    return originalFire(self, ...)
                end

                print("[AllTrade] Hookeado FireServer en " .. remote.Name)
            end
        end
    end
end

-- Auto-aceptar UI: busca botones de "Aceptar" y los pulsa
local function autoAcceptUI()
    local function findAcceptButtons(parent)
        local buttons = {}
        for _, d in ipairs(parent:GetDescendants()) do
            if d:IsA("TextButton") or d:IsA("ImageButton") then
                local text = string.lower(d.Text or "")
                if text:find("accept") or text:find("aceptar")
                    or text:find("confirm") or text:find("confirmar") then
                    table.insert(buttons, d)
                end
            end
        end
        return buttons
    end

    local roots = {}
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    pcall(function() table.insert(roots, LocalPlayer:WaitForChild("PlayerGui")) end)

    for _, root in ipairs(roots) do
        local buttons = findAcceptButtons(root)
        for _, btn in ipairs(buttons) do
            if btn.Visible and btn.Active then
                pcall(function() btn.Activated:Fire() end)
                print("[AllTrade] Auto-pulsado: " .. btn:GetFullName())
            end
        end
    end
end

function AllTrade.start()
    AllTrade.token += 1
    local myToken = AllTrade.token
    AllTrade.active = true

    print("[AllTrade] INICIADO")

    -- 1) Hookear remotes de trade
    pcall(hookTradeRemotes)

    -- 2) Auto-aceptar UI cada 0.3s
    task.spawn(function()
        while AllTrade.token == myToken and AllTrade.active and State.allTradeOn do
            pcall(autoAcceptUI)
            task.wait(0.3)
        end
    end)
end

function AllTrade.stop()
    AllTrade.token += 1
    AllTrade.active = false

    for _, conn in ipairs(AllTrade.hookConnections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(AllTrade.hookConnections)

    print("[AllTrade] DETENIDO")
end

----------------------------------------------------------------------
-- DISCORD
----------------------------------------------------------------------

local function addDiscordRow()
    local LINK = "https://discord.gg/jrxCDgveh"
    local row = makeRow(176)

    local message = Instance.new("TextLabel")
    message.BackgroundTransparency = 1
    message.Position = UDim2.fromOffset(10, 8)
    message.Size = UDim2.new(1, -20, 0, 70)
    message.TextWrapped = true
    styleText(message, 21, true)
    message.Parent = row

    local linkBox = Instance.new("TextBox")
    linkBox.Position = UDim2.fromOffset(10, 86)
    linkBox.Size = UDim2.new(1, -20, 0, 34)
    linkBox.BackgroundColor3 = Color3.fromRGB(24, 24, 29)
    linkBox.BorderSizePixel = 0
    linkBox.ClearTextOnFocus = false
    linkBox.TextEditable = false
    linkBox.Text = LINK
    styleText(linkBox, 17, true)
    applyCorner(linkBox, 3)
    applyStroke(linkBox, 2)
    linkBox.Parent = row

    local copyBtn = makeRedButton(
        row,
        "",
        UDim2.fromOffset(190, 36),
        UDim2.new(0.5, -95, 0, 130),
        20
    )

    local copyText = "COPIAR LINK"

    Lang.bind(function()
        message.Text = T("¡Únete a nuestro discord para mantenerte informado de Fortaleza Hub!")
        copyBtn.Text = T(copyText)
    end)

    local token = 0

    copyBtn.Activated:Connect(function()
        local copy = setclipboard or toclipboard
        local ok = false
        if copy then
            ok = pcall(copy, LINK)
        end

        copyText = ok and "✓ ¡COPIADO!" or "MANTÉN EL LINK"
        copyBtn.Text = T(copyText)

        token += 1
        local mine = token

        task.delay(2, function()
            if mine == token then
                copyText = "COPIAR LINK"
                copyBtn.Text = T(copyText)
            end
        end)
    end)

    registerRow(row, "DISCORD", "discord link servidor server unete join")
end

----------------------------------------------------------------------
-- CONFIGURACIÓN: IDIOMA
----------------------------------------------------------------------

local function addLanguageRow()
    local row = makeRow(46)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -70, 0, 44)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = row

    local expandBtn = makeRedButton(
        row,
        "▼",
        UDim2.fromOffset(46, 30),
        UDim2.new(1, -54, 0, 8),
        17
    )

    local options = {}

    for i, info in ipairs({
        {code = "es", name = "Español"},
        {code = "en", name = "English"},
    }) do
        local button, grad = makeRedButton(
            row,
            info.name,
            UDim2.new(1, -16, 0, 34),
            UDim2.fromOffset(8, 50 + (i - 1) * 42),
            20
        )
        button.Visible = false
        options[info.code] = {button = button, grad = grad, name = info.name}

        button.Activated:Connect(function()
            Lang.set(info.code)
        end)
    end

    local expanded = false

    expandBtn.Activated:Connect(function()
        expanded = not expanded

        for _, option in pairs(options) do
            option.button.Visible = expanded
        end

        row.Size = UDim2.new(1, -10, 0, expanded and 134 or 46)
        expandBtn.Text = expanded and "▲" or "▼"
    end)

    Lang.bind(function()
        label.Text = "› " .. T("Idioma")

        for code, option in pairs(options) do
            local active = code == Lang.current
            option.button.Text = (active and "✓ " or "") .. option.name
            option.grad.Color = active
                and ColorSequence.new(GREEN_TOP, GREEN_BOT)
                or ColorSequence.new(RED_TOP, RED_BOT)
        end
    end)

    registerRow(row, "CONFIG", "idioma language español english configuracion settings")
end

----------------------------------------------------------------------
-- SPEED HACK CON TIMER
----------------------------------------------------------------------

local function addSpeedHackRowWithTimer()
    local row = makeRow(46)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -96, 1, 0)
    Lang.bind(function() label.Text = "› " .. T("Speed Hack") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -8, 0.5, 0)
    btn.Size = UDim2.fromOffset(70, 32)
    btn.Text = "OFF"
    styleText(btn, 20, true)
    applyCorner(btn, 5)
    applyStroke(btn, 3)
    local grad = applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = row

    local timerRow = makeRow(46)
    timerRow.Visible = false

    local timerLabel = Instance.new("TextLabel")
    timerLabel.BackgroundTransparency = 1
    timerLabel.Position = UDim2.fromOffset(10, 0)
    timerLabel.Size = UDim2.new(1, -96, 1, 0)
    Lang.bind(function() timerLabel.Text = "› " .. T("Tiempo de Velocidad") end)
    timerLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(timerLabel, 20, true)
    timerLabel.Parent = timerRow

    local timerBtn = Instance.new("TextButton")
    timerBtn.AutoButtonColor = false
    timerBtn.BackgroundColor3 = WHITE
    timerBtn.BorderSizePixel = 0
    timerBtn.AnchorPoint = Vector2.new(1, 0.5)
    timerBtn.Position = UDim2.new(1, -8, 0.5, 0)
    timerBtn.Size = UDim2.fromOffset(70, 32)
    timerBtn.Text = "OFF"
    styleText(timerBtn, 18, true)
    applyCorner(timerBtn, 5)
    applyStroke(timerBtn, 3)
    local timerGrad = applyGradient(timerBtn, RED_TOP, RED_BOT)
    timerBtn.Parent = timerRow

    local sliderRow = makeRow(70)
    sliderRow.Visible = false

    local sLabel = Instance.new("TextLabel")
    sLabel.BackgroundTransparency = 1
    sLabel.Position = UDim2.fromOffset(10, 4)
    sLabel.Size = UDim2.new(0.68, -10, 0, 28)
    Lang.bind(function() sLabel.Text = "› " .. T("Tiempo de Velocidad") end)
    sLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(sLabel, 20, true)
    sLabel.Parent = sliderRow

    local sValueLabel = Instance.new("TextLabel")
    sValueLabel.BackgroundTransparency = 1
    sValueLabel.AnchorPoint = Vector2.new(1, 0)
    sValueLabel.Position = UDim2.new(1, -10, 0, 4)
    sValueLabel.Size = UDim2.new(0.3, 0, 0, 28)
    sValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    sValueLabel.Text = "2.00s"
    styleText(sValueLabel, 22, true)
    sValueLabel.Parent = sliderRow

    local sHit = Instance.new("TextButton")
    sHit.Text = ""
    sHit.AutoButtonColor = false
    sHit.BackgroundTransparency = 1
    sHit.Position = UDim2.new(0, 14, 0, 36)
    sHit.Size = UDim2.new(1, -28, 0, 28)
    sHit.Parent = sliderRow

    local sTrack = Instance.new("Frame")
    sTrack.AnchorPoint = Vector2.new(0, 0.5)
    sTrack.Position = UDim2.new(0, 0, 0.5, 0)
    sTrack.Size = UDim2.new(1, 0, 0, 12)
    sTrack.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    sTrack.BorderSizePixel = 0
    sTrack.ZIndex = 1
    applyCorner(sTrack, 4)
    applyStroke(sTrack, 2)
    sTrack.Parent = sHit

    local sFill = Instance.new("Frame")
    sFill.Size = UDim2.new(0, 0, 1, 0)
    sFill.BackgroundColor3 = WHITE
    sFill.BorderSizePixel = 0
    sFill.ZIndex = 2
    applyCorner(sFill, 4)
    applyGradient(sFill, GREEN_TOP, GREEN_BOT)
    sFill.Parent = sTrack

    local sKnob = Instance.new("Frame")
    sKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    sKnob.Size = UDim2.fromOffset(14, 26)
    sKnob.BackgroundColor3 = WHITE
    sKnob.BorderSizePixel = 0
    applyCorner(sKnob, 3)
    applyStroke(sKnob, 2)
    sKnob.ZIndex = 3
    sKnob.Parent = sHit

    local sValue = State.speedTimerValue
    local sMin, sMax = 0.5, 5.0

    local function renderS()
        local a = (sValue - sMin) / (sMax - sMin)
        sFill.Size = UDim2.new(a, 0, 1, 0)
        sKnob.Position = UDim2.new(a, 0, 0.5, 0)
        sValueLabel.Text = string.format("%.2fs", sValue)
    end

    renderS()

    local function setFromX(x)
        local w = sHit.AbsoluteSize.X
        if w <= 0 then return end

        local a = math.clamp((x - sHit.AbsolutePosition.X) / w, 0, 1)
        local raw = sMin + a * (sMax - sMin)
        local nv = math.floor(raw * 20 + 0.5) / 20

        if nv ~= sValue then
            sValue = nv
            State.speedTimerValue = nv
            renderS()
        end
    end

    local sDragging = false

    sHit.InputBegan:Connect(function(input)
        if isPress(input) then
            sDragging = true
            scroll.ScrollingEnabled = false
            setFromX(input.Position.X)
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if sDragging and isMove(input) then
            setFromX(input.Position.X)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if sDragging and isPress(input) then
            sDragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    local autoSliderRow = makeRow(70)
    autoSliderRow.Visible = false

    local aLabel = Instance.new("TextLabel")
    aLabel.BackgroundTransparency = 1
    aLabel.Position = UDim2.fromOffset(10, 4)
    aLabel.Size = UDim2.new(0.68, -10, 0, 28)
    Lang.bind(function() aLabel.Text = "› " .. T("Auto Speed") end)
    aLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(aLabel, 20, true)
    aLabel.Parent = autoSliderRow

    local aValueLabel = Instance.new("TextLabel")
    aValueLabel.BackgroundTransparency = 1
    aValueLabel.AnchorPoint = Vector2.new(1, 0)
    aValueLabel.Position = UDim2.new(1, -10, 0, 4)
    aValueLabel.Size = UDim2.new(0.3, 0, 0, 28)
    aValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    aValueLabel.Text = "1.00s"
    styleText(aValueLabel, 22, true)
    aValueLabel.Parent = autoSliderRow

    local aHit = Instance.new("TextButton")
    aHit.Text = ""
    aHit.AutoButtonColor = false
    aHit.BackgroundTransparency = 1
    aHit.Position = UDim2.new(0, 14, 0, 36)
    aHit.Size = UDim2.new(1, -28, 0, 28)
    aHit.Parent = autoSliderRow

    local aTrack = Instance.new("Frame")
    aTrack.AnchorPoint = Vector2.new(0, 0.5)
    aTrack.Position = UDim2.new(0, 0, 0.5, 0)
    aTrack.Size = UDim2.new(1, 0, 0, 12)
    aTrack.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    aTrack.BorderSizePixel = 0
    aTrack.ZIndex = 1
    applyCorner(aTrack, 4)
    applyStroke(aTrack, 2)
    aTrack.Parent = aHit

    local aFill = Instance.new("Frame")
    aFill.Size = UDim2.new(0, 0, 1, 0)
    aFill.BackgroundColor3 = WHITE
    aFill.BorderSizePixel = 0
    aFill.ZIndex = 2
    applyCorner(aFill, 4)
    applyGradient(aFill, GREEN_TOP, GREEN_BOT)
    aFill.Parent = aTrack

    local aKnob = Instance.new("Frame")
    aKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    aKnob.Size = UDim2.fromOffset(14, 26)
    aKnob.BackgroundColor3 = WHITE
    aKnob.BorderSizePixel = 0
    applyCorner(aKnob, 3)
    applyStroke(aKnob, 2)
    aKnob.ZIndex = 3
    aKnob.Parent = aHit

    local aValue = State.speedStopDuration
    local aMin, aMax = 0.5, 5.0

    local function renderA()
        local a = (aValue - aMin) / (aMax - aMin)
        aFill.Size = UDim2.new(a, 0, 1, 0)
        aKnob.Position = UDim2.new(a, 0, 0.5, 0)
        aValueLabel.Text = string.format("%.2fs", aValue)
    end

    renderA()

    local function setFromXA(x)
        local w = aHit.AbsoluteSize.X
        if w <= 0 then return end

        local a = math.clamp((x - aHit.AbsolutePosition.X) / w, 0, 1)
        local raw = aMin + a * (aMax - aMin)
        local nv = math.floor(raw * 20 + 0.5) / 20

        if nv ~= aValue then
            aValue = nv
            State.speedStopDuration = nv
            renderA()
        end
    end

    local aDragging = false

    aHit.InputBegan:Connect(function(input)
        if isPress(input) then
            aDragging = true
            scroll.ScrollingEnabled = false
            setFromXA(input.Position.X)
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if aDragging and isMove(input) then
            setFromXA(input.Position.X)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if aDragging and isPress(input) then
            aDragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    local speedOn = false

    local function updateTimerVisibility()
        local show = speedOn
        timerRow.Visible = show
        sliderRow.Visible = show
        autoSliderRow.Visible = show
    end

    local function setSpeed(value)
        speedOn = value and true or false
        btn.Text = speedOn and "ON" or "OFF"
        grad.Color = speedOn
            and ColorSequence.new(GREEN_TOP, GREEN_BOT)
            or ColorSequence.new(RED_TOP, RED_BOT)

        State.speedOn = speedOn

        if speedOn then
            Speed.start()
        else
            Speed.stop()
            if State.speedTimerOn then
                State.speedTimerOn = false
                timerBtn.Text = "OFF"
                timerGrad.Color = ColorSequence.new(RED_TOP, RED_BOT)
                SpeedTimer.stop()
            end
        end

        updateTimerVisibility()
    end

    btn.Activated:Connect(function()
        setSpeed(not speedOn)
    end)

    local timerOn = false

    local function setTimer(value)
        timerOn = value and true or false
        timerBtn.Text = timerOn and "ON" or "OFF"
        timerGrad.Color = timerOn
            and ColorSequence.new(GREEN_TOP, GREEN_BOT)
            or ColorSequence.new(RED_TOP, RED_BOT)

        State.speedTimerOn = timerOn

        if timerOn then
            if not State.speedOn then
                setSpeed(true)
            end
            SpeedTimer.start()
        else
            SpeedTimer.stop()
        end
    end

    timerBtn.Activated:Connect(function()
        setTimer(not timerOn)
    end)

    setSpeed(false)

    registerRow(row, "UTILIDAD", "Speed Hack velocidad speed")
    registerRow(timerRow, "UTILIDAD", "Tiempo de Velocidad Speed Time timer")
    registerRow(sliderRow, "UTILIDAD", "Tiempo de Velocidad Speed Time timer")
    registerRow(autoSliderRow, "UTILIDAD", "Auto Speed Tiempo de Velocidad")
end

----------------------------------------------------------------------
-- CONTENIDO DE LAS PESTAÑAS
----------------------------------------------------------------------

-- PVP
addToggleRow("PVP", "Good Mode", "god vida", function(on)
    State.goodOn = on
    if on then Good.start() else Good.stop() end
end)

addToggleRow("PVP", "Auto Hit", "ataque npc", function(on)
    State.autoHitOn = on
    if on then AutoHit.start() else AutoHit.stop() end
end)

addSliderRow("PVP", "Rango Auto Hit", "range rango alcance autohit", 5, 60, AutoHit.range, function(v)
    AutoHit.range = v
end)

-- UTILIDAD
addToggleRow("UTILIDAD", "Noclip", "atravesar", function(on)
    State.noclipOn = on
    if on then Noclip.start() else Noclip.stop() end
end)

addSpeedHackRowWithTimer()

addSliderRow("UTILIDAD", "Velocidad", "speed velocidad", 16, 200, State.speedValue, function(v)
    State.speedValue = v
end)

addToggleRow("UTILIDAD", "Salto", "jump saltar altura", function(on)
    State.jumpOn = on
    if on then Jump.start() else Jump.stop() end
end)

addSliderRow("UTILIDAD", "Fuerza de Salto", "jump saltar altura power", 50, 300, State.jumpValue, function(v)
    State.jumpValue = v
end)

addToggleRow("UTILIDAD", "I.S", "salto infinito infinite jump saltar cielo aire", function(on)
    State.infJumpOn = on
    if on then InfJump.start() else InfJump.stop() end
end)

addToggleRow("UTILIDAD", "Vuelo", "fly volar", function(on)
    State.flyOn = on
    if on then Fly.start() else Fly.stop() end
end)

addSliderRow("UTILIDAD", "Velocidad de Vuelo", "fly volar speed", 10, 150, State.flySpeed, function(v)
    State.flySpeed = v
end)

addToggleRow("UTILIDAD", "ESP", "enemigos jugadores vida distancia", function(on)
    State.espOn = on
    if on then ESP.start() else ESP.stop() end
end)

addESPPetsRow()

-- ADMIN ABUSE
addTPPetsRow()

-- VIP: All Trade (TP All quitado)
local function addAllTradeRow()
    local row = makeRow(46)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -96, 1, 0)
    Lang.bind(function() label.Text = "› " .. T("All Trade") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 22, true)
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -8, 0.5, 0)
    btn.Size = UDim2.fromOffset(70, 32)
    btn.Text = "OFF"
    styleText(btn, 20, true)
    applyCorner(btn, 5)
    applyStroke(btn, 3)
    local grad = applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = row

    local on = false

    local function set(value)
        on = value and true or false
        btn.Text = on and "ON" or "OFF"
        grad.Color = on
            and ColorSequence.new(GREEN_TOP, GREEN_BOT)
            or ColorSequence.new(RED_TOP, RED_BOT)

        State.allTradeOn = on

        if on then
            AllTrade.start()
        else
            AllTrade.stop()
        end
    end

    btn.Activated:Connect(function()
        set(not on)
    end)

    registerRow(row, "VIP", "All Trade trade scam aceptar auto accept trade intercambio")
end

addAllTradeRow()
addLanguageRow()

addDiscordRow()

track(searchBox:GetPropertyChangedSignal("Text"):Connect(refresh))
refresh()

----------------------------------------------------------------------
-- MINIMIZAR / CERRAR / MOVER
----------------------------------------------------------------------

local minimized = false
local bodyItems = {panel, searchBar}

for _, t in pairs(tabButtons) do
    table.insert(bodyItems, t.btn)
end

local iconBtn = makeRedButton(root, "🏰", UDim2.fromOffset(52, 46), UDim2.fromOffset(118, 0), 28)
iconBtn.Name = "MinimizedIcon"
iconBtn.Visible = false

local function setMinimized(value)
    minimized = value

    for _, item in ipairs(bodyItems) do
        item.Visible = not minimized
    end

    iconBtn.Visible = minimized
end

minBtn.Activated:Connect(function()
    setMinimized(true)
end)

do
    local pressing = false
    local moved = false
    local dragStart, startPos

    iconBtn.InputBegan:Connect(function(input)
        if isPress(input) then
            pressing = true
            moved = false
            dragStart = input.Position
            startPos = root.Position
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if pressing and isMove(input) then
            local delta = input.Position - dragStart

            if delta.Magnitude > 8 then
                moved = true
            end

            if moved then
                root.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + delta.X,
                    startPos.Y.Scale,
                    startPos.Y.Offset + delta.Y
                )
            end
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if pressing and isPress(input) then
            pressing = false

            if not moved then
                setMinimized(false)
            end
        end
    end))
end

local function cleanup()
    State.goodOn = false
    State.autoHitOn = false
    State.speedOn = false
    State.jumpOn = false
    State.infJumpOn = false
    State.noclipOn = false
    State.flyOn = false
    State.espOn = false
    State.espPetsOn = false
    State.allTradeOn = false
    State.speedTimerOn = false

    pcall(Good.stop)
    pcall(AutoHit.stop)
    pcall(Speed.stop)
    pcall(SpeedTimer.stop)
    pcall(Jump.stop)
    pcall(InfJump.stop)
    pcall(Noclip.stop)
    pcall(Fly.stop)
    pcall(ESP.stop)
    pcall(ESPPets.stop)
    pcall(AllTrade.stop)

    table.clear(Lang.listeners)

    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end

    table.clear(connections)

    if gui then gui:Destroy() end

    pcall(function()
        local env = getgenv()
        if env.FortalezaHubCleanup == cleanup then
            env.FortalezaHubCleanup = nil
        end
    end)
end

closeBtn.Activated:Connect(cleanup)

pcall(function()
    getgenv().FortalezaHubCleanup = cleanup
end)

-- Mover ventana
do
    local dragging = false
    local dragStart, startPos

    topbar.InputBegan:Connect(function(input)
        if not isPress(input) then return end
        if input.Target == minBtn or input.Target == closeBtn
            or (input.Target and input.Target.Parent == minBtn)
            or (input.Target and input.Target.Parent == closeBtn) then
            return
        end
        dragging = true
        dragStart = input.Position
        startPos = root.Position
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and isMove(input) then
            local delta = input.Position - dragStart

            root.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and isPress(input) then
            dragging = false
        end
    end))
end

----------------------------------------------------------------------
-- PANTALLA DE CARGA
----------------------------------------------------------------------

local function playLoadingScreen()
    root.Visible = false

    local overlay = Instance.new("CanvasGroup")
    overlay.Name = "Loading"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = BLACK
    overlay.BackgroundTransparency = 0.35
    overlay.BorderSizePixel = 0
    overlay.Active = true
    overlay.Parent = gui

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(340, 170)
    card.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    card.BackgroundTransparency = 0.15
    card.BorderSizePixel = 0
    card.Parent = overlay
    applyCorner(card, 5)
    applyStroke(card, 4)

    local cardScale = Instance.new("UIScale")
    cardScale.Scale = uiScale.Scale
    cardScale.Parent = card

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 52)
    head.BackgroundColor3 = WHITE
    head.BorderSizePixel = 0
    head.Parent = card
    applyCorner(head, 5)
    applyGradient(head, RED_TOP, RED_BOT)

    local headLine = Instance.new("Frame")
    headLine.Size = UDim2.new(1, 0, 0, 3)
    headLine.Position = UDim2.new(0, 0, 1, -3)
    headLine.BackgroundColor3 = BLACK
    headLine.BorderSizePixel = 0
    headLine.Parent = head

    local headText = Instance.new("TextLabel")
    headText.BackgroundTransparency = 1
    headText.Size = UDim2.new(1, 0, 1, -3)
    headText.Text = "FORTALEZA HUB"
    styleText(headText, 34, true)
    headText.Parent = head

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.fromOffset(10, 62)
    status.Size = UDim2.new(1, -20, 0, 28)
    status.Text = T("Cargando interfaz...")
    styleText(status, 22, true)
    status.Parent = card

    local loadingTrack = Instance.new("Frame")
    loadingTrack.Position = UDim2.fromOffset(20, 100)
    loadingTrack.Size = UDim2.new(1, -40, 0, 24)
    loadingTrack.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    loadingTrack.BorderSizePixel = 0
    loadingTrack.Parent = card
    applyCorner(loadingTrack, 4)
    applyStroke(loadingTrack, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = WHITE
    fill.BorderSizePixel = 0
    fill.Parent = loadingTrack
    applyCorner(fill, 4)
    applyGradient(fill, RED_TOP, RED_BOT)

    local pct = Instance.new("TextLabel")
    pct.BackgroundTransparency = 1
    pct.Size = UDim2.new(1, 0, 1, 0)
    pct.ZIndex = 2
    pct.Text = "0%"
    styleText(pct, 16, true)
    pct.Parent = loadingTrack

    local ver = Instance.new("TextLabel")
    ver.BackgroundTransparency = 1
    ver.Position = UDim2.new(0, 10, 1, -28)
    ver.Size = UDim2.new(1, -20, 0, 20)
    ver.Text = VERSION
    styleText(ver, 14, true)
    ver.Parent = card

    local STEPS = 30

    for i = 1, STEPS do
        if not gui.Parent then return end

        local a = i / STEPS
        fill.Size = UDim2.new(a, 0, 1, 0)
        pct.Text = math.floor(a * 100) .. "%"

        if a >= 1 then
            status.Text = T("¡Listo!")
        elseif a >= 0.6 then
            status.Text = T("Preparando funciones...")
        end

        task.wait(0.08)
    end

    task.wait(0.2)
    if not gui.Parent then return end

    local tween = TweenService:Create(
        overlay,
        TweenInfo.new(0.4),
        {GroupTransparency = 1}
    )

    tween:Play()
    tween.Completed:Wait()

    overlay:Destroy()
    root.Visible = true
end

task.spawn(playLoadingScreen)

print("[FortalezaHub] " .. VERSION .. " cargado")
