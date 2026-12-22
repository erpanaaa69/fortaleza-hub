--[[
    FORTALEZA HUB | V2.1
    Para Delta Executor (Android) - Luau
    Interfaz: PVP / UTILIDAD / ADMIN ABUSE / CONFIGURACIÓN.
    Uso previsto: SOLO entornos propios, privados o autorizados.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local LocalPlayer = Players.LocalPlayer
local VERSION = "V2.1"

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
end

-- SALTO (fuerza de salto ajustable)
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
end

-- I.S (salto infinito)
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

    -- FIX: frenar el impulso vertical residual si estaba en el aire.
    local root = getRoot()
    if root then
        local v = root.AssemblyLinearVelocity
        if v.Y > 0 then
            root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
        end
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
                part.CanCollide = false
                Noclip.changed[part] = true
            end
        end
    end)
end

function Noclip.stop()
    if Noclip.conn then
        Noclip.conn:Disconnect()
        Noclip.conn = nil
    end
    for part in pairs(Noclip.changed) do
        if part.Parent then part.CanCollide = true end
    end
    Noclip.changed = setmetatable({}, {__mode = "k"})
end

-- VUELO
local Fly = {conn = nil, att = nil, lv = nil, platformWas = false}

local function flyClearObjects()
    if Fly.lv then Fly.lv:Destroy() Fly.lv = nil end
    if Fly.att then Fly.att:Destroy() Fly.att = nil end
end

function Fly.start()
    if Fly.conn then return end

    -- FIX: desactivar gravedad del humanoid para evitar caídas y jitter.
    local hum = getHumanoid()
    if hum then
        Fly.platformWas = hum.PlatformStand
        hum.PlatformStand = true
    end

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

    -- FIX: restaurar PlatformStand.
    local hum = getHumanoid()
    if hum then
        hum.PlatformStand = Fly.platformWas
    end
end

-- GOOD MODE
local Good = {
    healthConn = nil,
    charConn = nil,
    loop = nil,
    walk = 16,
    jumpPower = 50,
    jumpHeight = 7.2,
    lastHum = nil,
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

    Good.lastHum = hum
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

    -- FIX: restaurar stats guardados si seguimos en el mismo humanoid.
    local hum = getHumanoid()
    if hum and Good.lastHum == hum then
        if not State.speedOn and hum.WalkSpeed ~= Good.walk then
            hum.WalkSpeed = Good.walk
        end
        if not State.jumpOn then
            if hum.UseJumpPower then
                if hum.JumpPower ~= Good.jumpPower then
                    hum.JumpPower = Good.jumpPower
                end
            elseif hum.JumpHeight ~= Good.jumpHeight then
                hum.JumpHeight = Good.jumpHeight
            end
        end
    end
    Good.lastHum = nil
end

-- AUTO HIT
local AutoHit = {token = 0, npcs = {}, lastScan = 0, range = 12}

local function autoHitScan()
    local list = {}
    local myChar = getChar()

    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Humanoid") and d.Parent and d.Parent ~= myChar
            and not Players:GetPlayerFromCharacter(d.Parent) then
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

            -- FIX: exigir que el tool esté equipado (hijo del personaje).
            if root and tool and tool.Parent == char then
                for _, hum in ipairs(AutoHit.npcs) do
                    local model = hum.Parent
                    local npcRoot = model and model:FindFirstChild("HumanoidRootPart")

                    if npcRoot and hum.Health > 0
                        and (npcRoot.Position - root.Position).Magnitude <= AutoHit.range then
                        pcall(function() tool:Activate() end)
                        break
                    end
                end
            end

            task.wait(0.2)
        end
    end)
end

function AutoHit.stop()
    AutoHit.token += 1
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

-- Contenido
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

-- Búsqueda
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
searchLabel.Text = "Search"
searchLabel.TextXAlignment = Enum.TextXAlignment.Left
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
searchBox.PlaceholderText = "Filtrar funciones..."
searchBox.PlaceholderColor3 = Color3.fromRGB(170, 170, 170)
searchBox.Text = ""
searchBox.ClearTextOnFocus = false
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.Parent = searchBar
applyCorner(searchBox, 3)
applyStroke(searchBox, 2)

-- Filas y pestañas
local rows = {}
local rowOrder = 0
local currentTab = "PVP"
local tabButtons = {}

local noResults = Instance.new("TextLabel")
noResults.BackgroundTransparency = 1
noResults.Size = UDim2.new(1, -10, 0, 50)
noResults.Text = "Sin resultados"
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
    label.Text = "› " .. name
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

local function addSliderRow(tab, name, alias, minV, maxV, default, onChange)
    local row = makeRow(70)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(10, 4)
    label.Size = UDim2.new(0.68, -10, 0, 28)
    label.Text = "› " .. name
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
    applyCorner(trackBar, 4)
    applyStroke(trackBar, 2)
    trackBar.Parent = hit

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = WHITE
    fill.BorderSizePixel = 0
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
    knob.ZIndex = 2
    knob.Parent = hit

    local value = default

    local function render()
        local a = (value - minV) / (maxV - minV)
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
    end

    render()

    local function setFromX(x)
        local w = hit.AbsoluteSize.X
        if w <= 0 then return end

        local a = math.clamp((x - hit.AbsolutePosition.X) / w, 0, 1)
        local nv = math.floor(minV + a * (maxV - minV) + 0.5)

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
    return function(v)
        if type(v) == "number" then
            value = math.clamp(math.floor(v + 0.5), minV, maxV)
            render()
        end
    end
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
    s.Text = "🚧 PRÓXIMAMENTE..."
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

    btn.Activated:Connect(function()
        searchBox.Text = ""
        selectTab(tab)
    end)

    tabButtons[tab] = {btn = btn, grad = grad}
    return btn
end

addTabButton("PVP", "⚔️ PVP", 0, 44)
addTabButton("UTILIDAD", "🛠️ UTILIDAD", 0, 100)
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
    if not plr or plr.Parent == nil then return end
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
    -- FIX: limpiar entradas huérfanas (jugadores que ya no existen).
    for plr in pairs(ESP.entries) do
        if not plr or plr.Parent == nil then
            espRemove(plr)
        end
    end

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
-- ESP PETS V1.5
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

-- FIX: inicializar filtros dinámicamente desde rarityNames.
local ESPPets = {
    conn = nil,
    entries = {},
    folder = nil,
    acc = 0,
    scanAcc = 0,
    filters = {},
}
for _, info in ipairs(rarityNames) do
    ESPPets.filters[info.key] = true
end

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

    local collapsed = s:gsub("%s+", " ")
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

local function espPetsIsAllowed(model)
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

    -- FIX: usar CollectionService si el juego etiqueta mascotas.
    for _, tag in ipairs({"Pet", "Mascota", "Egg", "Huevo", "Animal"}) do
        local ok, tagged = pcall(function()
            return CollectionService:GetTagged(tag)
        end)
        if ok and type(tagged) == "table" then
            for _, model in ipairs(tagged) do
                if model:IsA("Model") then
                    candidates[model] = true
                end
            end
        end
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

        -- FIX: escaneo menos frecuente para no cargar en mapas grandes.
        if ESPPets.scanAcc >= 3 then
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
    filterPanel.Size = UDim2.new(1, -16, 0, 92)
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

        data.button.Text = (enabled and "✓ " or "○ ") .. info.label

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

        renderFilter(info)
    end

    local expanded = false

    expandBtn.Activated:Connect(function()
        expanded = not expanded
        filterPanel.Visible = expanded
        row.Size = UDim2.new(1, -10, 0, expanded and 148 or 46)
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
        "ESP Pets mascotas animales rareza comun poco comun rara epica legendaria mitica secreto divino"
    )
end

----------------------------------------------------------------------
-- TP PETS (pestaña ADMIN ABUSE)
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

-- FIX: exigir prompt de compra o contenedor de tienda.
local TP_BASE_WORDS = {
    base = true, bases = true, plot = true, plots = true,
    slot = true, slots = true, home = true, casa = true,
}

local TP_SHOP_WORDS = {
    shop = true, tienda = true, store = true, market = true,
    mercadillo = true, egg = true, huevo = true, pet = true,
    mascota = true, adopt = true, adoptme = true,
}

local TP_OWNER_KEYS = {
    owner = true, ownerid = true, ownername = true, userid = true, player = true,
}

local function tpPromptKind(model)
    local steal = false

    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("ProximityPrompt") then
            local t = string.lower(item.ActionText .. " " .. item.ObjectText)

            if t:find("compr", 1, true) or t:find("buy", 1, true)
                or t:find("purchase", 1, true) then
                return "buy"
            end

            if t:find("robar", 1, true) or t:find("steal", 1, true)
                or t:find("coger", 1, true) or t:find("recog", 1, true)
                or t:find("take", 1, true) or t:find("grab", 1, true)
                or t:find("collect", 1, true) then
                steal = true
            end
        end
    end

    return steal and "steal" or nil
end

local function tpIsShopPet(model)
    local current = model.Parent
    local inShopContainer = false

    while current and current ~= workspace do
        local s = tostring(current.Name)
        s = s:gsub("(%l)(%u)", "%1 %2")
        s = s:gsub("[_%-%.%d]", " ")
        s = string.lower(s)

        for word in s:gmatch("%a+") do
            if TP_BASE_WORDS[word] then return false end
            if TP_SHOP_WORDS[word] then inShopContainer = true end
        end

        if Players:FindFirstChild(current.Name) then return false end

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

    local kind = tpPromptKind(model)
    if kind == "steal" then return false end
    if kind == "buy" then return true end

    -- Sin prompt de compra/robo: solo aceptar si está en contenedor de tienda.
    return inShopContainer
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
        e.rarity or "Rareza ?",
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
    badgeLbl.Text = variant.label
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
    status.Text = "Pulsa BUSCAR para ver las mascotas del mapa"
    status.TextWrapped = true
    styleText(status, 15, true)
    status.Parent = box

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
            status.Text = "⚠ Esa mascota ya no está. Pulsa BUSCAR."
            return
        end

        if not myRoot then
            status.Text = "⚠ Tu personaje no está disponible."
            return
        end

        local rotation = myRoot.CFrame - myRoot.CFrame.Position
        myRoot.AssemblyLinearVelocity = Vector3.zero
        myRoot.CFrame = CFrame.new(part.Position + Vector3.new(0, 4, 0)) * rotation

        status.Text = "✓ Teletransportado a " .. e.name
            .. (e.number and (" #" .. e.number) or "")
            .. " (" .. TP_VARIANTS[e.variant].label .. ")"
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
            status.Text = "No se ha encontrado ninguna mascota ahora mismo"
            return
        end

        if #shown == 0 then
            status.Text = string.format(
                "Ninguna mascota con esos filtros (hay %d en total)",
                #lastList
            )
            return
        end

        status.Text = string.format(
            "%d de %d mascotas · toca una para ir",
            #shown,
            #lastList
        )

        for i, e in ipairs(shown) do
            tpBuildEntry(list, e, i, function()
                teleportTo(e)
            end)
        end
    end

    local function scan()
        local ok, result = pcall(tpCollect)

        if not ok then
            clearList()
            lastList = nil
            status.Text = "⚠ Error al buscar mascotas"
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

        data.button.Text = (enabled and "✓ " or "○ ") .. info.label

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

        renderFilter(info)
    end

    local expanded = false

    expandBtn.Activated:Connect(function()
        expanded = not expanded
        filterPanel.Visible = expanded
        expandBtn.Text = expanded and "▲" or "▼"
    end)

    searchBtn.Activated:Connect(scan)

    registerRow(box, "ADMIN", "TP Pets teletransporte teleport mascotas animales oro diamante normal rareza filtro comun poco comun rara epica legendaria mitica secreto divino")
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

-- FIX: slider de AutoHit Range (nuevo).
addSliderRow("PVP", "Auto Hit Rango", "ataque npc rango distancia", 5, 50, AutoHit.range, function(v)
    AutoHit.range = v
end)

local speedSetters = {}

local function onSpeedToggle(on)
    State.speedOn = on

    for _, setter in ipairs(speedSetters) do
        setter(on, true)
    end

    if on then Speed.start() else Speed.stop() end
end

table.insert(
    speedSetters,
    addToggleRow("PVP", "Speed Hack", "velocidad", onSpeedToggle)
)

-- UTILIDAD
addToggleRow("UTILIDAD", "Noclip", "atravesar", function(on)
    State.noclipOn = on
    if on then Noclip.start() else Noclip.stop() end
end)

table.insert(
    speedSetters,
    addToggleRow("UTILIDAD", "Speed Hack", "velocidad", onSpeedToggle)
)

-- FIX: si el slider baja a 16, desactivar Speed automáticamente.
addSliderRow("UTILIDAD", "Velocidad", "speed", 16, 200, State.speedValue, function(v)
    State.speedValue = v
    if v <= 16 and State.speedOn then
        onSpeedToggle(false)
    end
end)

addToggleRow("UTILIDAD", "Salto", "jump saltar altura", function(on)
    State.jumpOn = on
    if on then Jump.start() else Jump.stop() end
end)

addSliderRow("UTILIDAD", "Fuerza de Salto", "jump saltar altura", 50, 300, State.jumpValue, function(v)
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

addSliderRow("UTILIDAD", "Velocidad de Vuelo", "fly volar", 10, 150, State.flySpeed, function(v)
    State.flySpeed = v
end)

addToggleRow("UTILIDAD", "ESP", "enemigos jugadores vida distancia", function(on)
    State.espOn = on
    if on then ESP.start() else ESP.stop() end
end)

addESPPetsRow()

-- ADMIN ABUSE
addTPPetsRow()
addPlaceholder("VIP", "VIP 👑")
addPlaceholder("CONFIG", "CONFIGURACIÓN")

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

    pcall(Good.stop)
    pcall(AutoHit.stop)
    pcall(Speed.stop)
    pcall(Jump.stop)
    pcall(InfJump.stop)
    pcall(Noclip.stop)
    pcall(Fly.stop)
    pcall(ESP.stop)
    pcall(ESPPets.stop)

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
        if isPress(input) then
            dragging = true
            dragStart = input.Position
            startPos = root.Position
        end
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
-- PANTALLA DE CARGA (con fallback para CanvasGroup)
----------------------------------------------------------------------

local function playLoadingScreen()
    root.Visible = false

    local overlay
    local useCanvasGroup = false

    local okCG, cg = pcall(function()
        local obj = Instance.new("CanvasGroup")
        obj.Name = "Loading"
        obj.Size = UDim2.fromScale(1, 1)
        obj.BackgroundColor3 = BLACK
        obj.BackgroundTransparency = 0.35
        obj.BorderSizePixel = 0
        obj.Active = true
        obj.Parent = gui
        return obj
    end)

    if okCG and cg then
        overlay = cg
        useCanvasGroup = true
    else
        local fr = Instance.new("Frame")
        fr.Name = "Loading"
        fr.Size = UDim2.fromScale(1, 1)
        fr.BackgroundColor3 = BLACK
        fr.BackgroundTransparency = 0.35
        fr.BorderSizePixel = 0
        fr.Active = true
        fr.Parent = gui
        overlay = fr
    end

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
    status.Text = "Cargando interfaz..."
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
            status.Text = "¡Listo!"
        elseif a >= 0.6 then
            status.Text = "Preparando funciones..."
        end

        task.wait(0.08)
    end

    task.wait(0.2)
    if not gui.Parent then return end

    if useCanvasGroup then
        local ok, tween = pcall(function()
            local t = TweenService:Create(
                overlay,
                TweenInfo.new(0.4),
                {GroupTransparency = 1}
            )
            t:Play()
            t.Completed:Wait()
        end)
        if not ok then
            task.wait(0.4)
        end
    else
        task.wait(0.4)
    end

    overlay:Destroy()
    root.Visible = true
end

task.spawn(function()
    pcall(playLoadingScreen)
end)

print("[FortalezaHub] " .. VERSION .. " cargado")
