--[[
    KALYX HUB | V1.8.0
    Para Delta Executor (Android) - Luau
    - Logo vectorial Kalyx afinado (sin Asset ID)
    - Pantalla de carga futurista animada
    - Auto Cash solo en TU base
    - Guardado automático al cerrar / salir
    - Anti AFK (30s - 5min)
    - Fix guardado de configuración
    Uso previsto: SOLO entornos propios, privados o autorizados.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local VERSION = "1.8.0"
local DISCORD_LINK = "https://discord.gg/Q34z75Cxr"

do
    local ok, env = pcall(function() return getgenv() end)
    if ok and type(env) == "table" and type(env.KalyxHubCleanup) == "function" then
        pcall(env.KalyxHubCleanup)
    end
end

local EXECUTOR = "Desconocido"
pcall(function()
    if type(identifyexecutor) == "function" then
        local ok, name = pcall(identifyexecutor)
        if ok and type(name) == "string" and #name > 0 then EXECUTOR = name end
    elseif type(getexecutorname) == "function" then
        local ok, name = pcall(getexecutorname)
        if ok and type(name) == "string" and #name > 0 then EXECUTOR = name end
    end
end)

local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function getChar() return LocalPlayer.Character end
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
    speedTimerOn = false,
    speedTimerValue = 2,
    speedStopDuration = 1,
    fastLoadOn = false,
    coordsOn = false,
    spamOn = false,
    antiAfkOn = false,
    antiAfkInterval = 60,
    autoCashOn = false,
    autoCashInterval = 60,
}

----------------------------------------------------------------------
-- CONFIGURACIÓN
----------------------------------------------------------------------

local Config = {
    file = "KalyxHub_config.json",
    uiRefs = {},
}

local AutoHit, ESPPets, TPFilters, TPVariantFilters, Lang

local function safeCollect()
    local data = {version = VERSION}
    data.speedValue = State.speedValue
    data.jumpValue = State.jumpValue
    data.flySpeed = State.flySpeed
    data.speedTimerValue = State.speedTimerValue
    data.speedStopDuration = State.speedStopDuration
    data.antiAfkInterval = State.antiAfkInterval
    data.autoCashInterval = State.autoCashInterval
    if AutoHit and type(AutoHit.range) == "number" then
        data.autoHitRange = AutoHit.range
    end
    if ESPPets then
        data.espPetsOnlyShop = ESPPets.onlyShop
        data.espPetsFilters = {}
        for k, v in pairs(ESPPets.filters) do data.espPetsFilters[k] = v end
    end
    if TPFilters then
        data.tpFilters = {}
        for k, v in pairs(TPFilters) do data.tpFilters[k] = v end
    end
    if TPVariantFilters then
        data.tpVariantFilters = {}
        for k, v in pairs(TPVariantFilters) do data.tpVariantFilters[k] = v end
    end
    if Lang then
        data.language = Lang.current
    end
    return data
end

local function saveConfig()
    local ok, data = pcall(safeCollect)
    if not ok or type(data) ~= "table" then return false, "Error collect" end
    local ok2, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok2 or type(encoded) ~= "string" then return false, "Error encode" end

    local success = false
    for attempt = 1, 3 do
        local ok3 = pcall(function()
            if type(writefile) == "function" then
                writefile(Config.file, encoded)
            else
                error("writefile no disponible en este ejecutor")
            end
        end)
        if ok3 then
            success = true
            break
        end
        task.wait(0.1)
    end
    if not success then return false, "Error write" end

    local verify = pcall(function()
        return isfile(Config.file) and readfile(Config.file) == encoded
    end)
    if not verify then return false, "Verificación fallida" end

    return true, "✓ Guardado"
end

local function applyLoadedConfig(data)
    if type(data) ~= "table" then return false end
    if type(data.speedValue) == "number" then State.speedValue = data.speedValue end
    if type(data.jumpValue) == "number" then State.jumpValue = data.jumpValue end
    if type(data.flySpeed) == "number" then State.flySpeed = data.flySpeed end
    if type(data.speedTimerValue) == "number" then State.speedTimerValue = data.speedTimerValue end
    if type(data.speedStopDuration) == "number" then State.speedStopDuration = data.speedStopDuration end
    if type(data.antiAfkInterval) == "number" then State.antiAfkInterval = data.antiAfkInterval end
    if type(data.autoCashInterval) == "number" then State.autoCashInterval = data.autoCashInterval end
    if AutoHit and type(data.autoHitRange) == "number" then AutoHit.range = data.autoHitRange end
    if ESPPets then
        if type(data.espPetsOnlyShop) == "boolean" then ESPPets.onlyShop = data.espPetsOnlyShop end
        if type(data.espPetsFilters) == "table" then
            for k, v in pairs(data.espPetsFilters) do
                if ESPPets.filters[k] ~= nil and type(v) == "boolean" then
                    ESPPets.filters[k] = v
                end
            end
        end
    end
    if TPFilters and type(data.tpFilters) == "table" then
        for k, v in pairs(data.tpFilters) do
            if TPFilters[k] ~= nil and type(v) == "boolean" then
                TPFilters[k] = v
            end
        end
    end
    if TPVariantFilters and type(data.tpVariantFilters) == "table" then
        for k, v in pairs(data.tpVariantFilters) do
            if TPVariantFilters[k] ~= nil and type(v) == "boolean" then
                TPVariantFilters[k] = v
            end
        end
    end
    if Lang and type(data.language) == "string" then
        if data.language == "en" or data.language == "es" then
            Lang.current = data.language
        end
    end
    return true
end

local function loadConfig()
    local ok, exists = pcall(function() return isfile(Config.file) end)
    if not ok or not exists then return false end
    local ok2, content = pcall(function() return readfile(Config.file) end)
    if not ok2 or type(content) ~= "string" or #content == 0 then return false end
    local ok3, data = pcall(function() return HttpService:JSONDecode(content) end)
    if not ok3 or type(data) ~= "table" then return false end
    return applyLoadedConfig(data)
end

local function refreshUIFromConfig()
    for name, ref in pairs(Config.uiRefs) do
        if type(ref) == "table" and type(ref.set) == "function" then
            if name == "speedValue" then ref.set(State.speedValue) end
            if name == "jumpValue" then ref.set(State.jumpValue) end
            if name == "flySpeed" then ref.set(State.flySpeed) end
            if name == "autoHitRange" and AutoHit then ref.set(AutoHit.range) end
            if name == "speedTimerValue" then ref.set(State.speedTimerValue) end
            if name == "speedStopDuration" then ref.set(State.speedStopDuration) end
            if name == "antiAfkInterval" then ref.set(State.antiAfkInterval) end
            if name == "autoCashInterval" then ref.set(State.autoCashInterval) end
        end
    end
end

----------------------------------------------------------------------
-- FUNCIONES
----------------------------------------------------------------------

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
    if Speed.conn then Speed.conn:Disconnect() Speed.conn = nil end
    local hum = getHumanoid()
    if hum and Speed.lastHum == hum then hum.WalkSpeed = Speed.original end
    Speed.lastHum = nil
    Speed.original = 16
end

local SpeedTimer = {token = 0, active = false}
function SpeedTimer.start()
    SpeedTimer.token += 1
    local myToken = SpeedTimer.token
    if SpeedTimer.active then return end
    SpeedTimer.active = true
    task.spawn(function()
        while SpeedTimer.token == myToken and State.speedTimerOn and State.speedOn do
            task.wait(State.speedTimerValue)
            if SpeedTimer.token ~= myToken or not State.speedTimerOn or not State.speedOn then break end
            if Speed.conn then Speed.conn:Disconnect() Speed.conn = nil end
            local hum = getHumanoid()
            if hum and Speed.lastHum == hum then hum.WalkSpeed = Speed.original end
            Speed.lastHum = nil
            Speed.original = 16
            task.wait(State.speedStopDuration)
            if SpeedTimer.token ~= myToken or not State.speedTimerOn or not State.speedOn then break end
            Speed.start()
        end
        SpeedTimer.active = false
    end)
end
function SpeedTimer.stop()
    SpeedTimer.token += 1
    SpeedTimer.active = false
end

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
            if hum.JumpPower ~= State.jumpValue then hum.JumpPower = State.jumpValue end
        else
            local height = (State.jumpValue ^ 2) / (2 * workspace.Gravity)
            if math.abs(hum.JumpHeight - height) > 0.01 then hum.JumpHeight = height end
        end
    end)
end
function Jump.stop()
    if Jump.conn then Jump.conn:Disconnect() Jump.conn = nil end
    local hum = getHumanoid()
    if hum and Jump.lastHum == hum then
        hum.JumpPower = Jump.origPower
        hum.JumpHeight = Jump.origHeight
    end
    Jump.lastHum = nil
    Jump.origPower = 50
    Jump.origHeight = 7.2
end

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
            local power = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
            local v = root.AssemblyLinearVelocity
            if v.Y < power then root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z) end
        end
    end)
end
function InfJump.stop()
    if InfJump.conn then InfJump.conn:Disconnect() InfJump.conn = nil end
end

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
    if Noclip.conn then Noclip.conn:Disconnect() Noclip.conn = nil end
    for part, orig in pairs(Noclip.changed) do
        if part.Parent then part.CanCollide = orig end
    end
    Noclip.changed = setmetatable({}, {__mode = "k"})
end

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
        if not root or not hum or not cam then flyClearObjects() return end
        if not Fly.lv or not Fly.lv.Parent or not Fly.att or Fly.att.Parent ~= root then
            flyClearObjects()
            local att = Instance.new("Attachment")
            att.Name = "KH_FlyAttachment"
            att.Parent = root
            local lv = Instance.new("LinearVelocity")
            lv.Name = "KH_FlyVelocity"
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
    if Fly.conn then Fly.conn:Disconnect() Fly.conn = nil end
    flyClearObjects()
end

local Good = {healthConn = nil, charConn = nil, loop = nil, walk = 16, jumpPower = 50, jumpHeight = 7.2, anchoredChanged = {}}
local function goodSaveStats(hum)
    if hum.WalkSpeed > 0 then Good.walk = hum.WalkSpeed end
    if hum.JumpPower > 0 then Good.jumpPower = hum.JumpPower end
    if hum.JumpHeight > 0 then Good.jumpHeight = hum.JumpHeight end
end
local function goodBind(hum)
    if Good.healthConn then Good.healthConn:Disconnect() Good.healthConn = nil end
    goodSaveStats(hum)
    Good.healthConn = hum.HealthChanged:Connect(function(health)
        if State.goodOn and health > 0 and health < hum.MaxHealth then hum.Health = hum.MaxHealth end
    end)
    if hum.Health > 0 then hum.Health = hum.MaxHealth end
end
local function goodAntiFreeze()
    local char = getChar()
    local hum = getHumanoid()
    if not char or not hum or hum.Health <= 0 then return end
    if hum.PlatformStand then hum.PlatformStand = false end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll then
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and part.Anchored then
            Good.anchoredChanged[part] = true
            part.Anchored = false
        end
    end
    if hum.WalkSpeed <= 0 then hum.WalkSpeed = State.speedOn and State.speedValue or Good.walk end
    if hum.UseJumpPower then
        if hum.JumpPower <= 0 then hum.JumpPower = Good.jumpPower end
    elseif hum.JumpHeight <= 0 then hum.JumpHeight = Good.jumpHeight end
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
        elseif hum.JumpHeight <= 0 then hum.JumpHeight = Good.jumpHeight end
    end
    for part in pairs(Good.anchoredChanged) do
        if part.Parent then part.Anchored = true end
    end
    Good.anchoredChanged = {}
end

----------------------------------------------------------------------
-- ANTI AFK
----------------------------------------------------------------------

local AntiAFK = {token = 0, active = false}
function AntiAFK.start()
    AntiAFK.token += 1
    local myToken = AntiAFK.token
    if AntiAFK.active then return end
    AntiAFK.active = true
    task.spawn(function()
        while AntiAFK.token == myToken and State.antiAfkOn do
            task.wait(State.antiAfkInterval)
            if AntiAFK.token ~= myToken or not State.antiAfkOn then break end
            local hum = getHumanoid()
            local root = getRoot()
            local char = getChar()
            if hum and root and char and hum.Health > 0 then
                pcall(function() hum.Jump = true end)
                task.wait(0.15)
                pcall(function()
                    local cf = root.CFrame
                    root.CFrame = cf * CFrame.Angles(0, math.rad(35), 0)
                end)
                task.wait(0.1)
                pcall(function()
                    local dir = Vector3.new(math.random(-2, 2), 0, math.random(-2, 2))
                    if dir.Magnitude > 0 then
                        root.AssemblyLinearVelocity = dir.Unit * 12
                    end
                end)
            end
        end
        AntiAFK.active = false
    end)
end
function AntiAFK.stop()
    AntiAFK.token += 1
    AntiAFK.active = false
end

----------------------------------------------------------------------
-- AUTO CASH (SOLO TU BASE)
----------------------------------------------------------------------

local AutoCash = {token = 0, active = false, lastScan = 0, cashItems = {}}

local CASH_NAME_WORDS = {
    "cash", "money", "dinero", "coins", "coin", "moneda", "billete",
    "dollar", "dollars", "efectivo", "pago", "recompensa", "reward",
    "collect", "recolectar", "pickup", "gema", "gem", "gemas"
}

local function isCashObject(obj)
    if not obj or not obj.Parent then return false end
    local name = string.lower(obj.Name)
    for _, w in ipairs(CASH_NAME_WORDS) do
        if name:find(w, 1, true) then return true end
    end
    if obj:IsA("ProximityPrompt") then
        local t = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or ""))
        for _, w in ipairs(CASH_NAME_WORDS) do
            if t:find(w, 1, true) then return true end
        end
    end
    return false
end

-- Verifica si el objeto está dentro de TU base
local function isInMyBase(obj)
    if not obj then return false end
    local myName = string.lower(LocalPlayer.Name)
    local myDisplay = string.lower(LocalPlayer.DisplayName)
    local myId = tostring(LocalPlayer.UserId)

    local current = obj
    local depth = 0
    while current and current ~= workspace and depth < 15 do
        depth += 1
        local name = string.lower(tostring(current.Name))

        -- Nombre de la base contiene mi nombre o DisplayName
        if name:find(myName, 1, true) or name:find(myDisplay, 1, true) then
            return true
        end

        -- Atributos de dueño
        local ok, attrs = pcall(function() return current:GetAttributes() end)
        if ok and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local kl = string.lower(tostring(k))
                local vs = tostring(v)
                if (kl:find("owner") or kl:find("userid") or kl:find("player") or kl:find("dueno") or kl:find("dueño"))
                    and (vs == myId or string.lower(vs) == myName or string.lower(vs) == myDisplay) then
                    return true
                end
            end
        end

        -- Etiquetas de texto con mi nombre
        if current:IsA("TextLabel") or current:IsA("BillboardGui") then
            local txt = string.lower(current.Text or "")
            if txt:find(myName, 1, true) or txt:find(myDisplay, 1, true) then
                return true
            end
        end

        current = current.Parent
    end
    return false
end

local function autoCashScan()
    local list = {}
    local myRoot = getRoot()
    if not myRoot then return list end
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and isCashObject(d) then
            local parent = d.Parent
            if parent and parent:IsA("BasePart") and isInMyBase(parent) then
                local dist = (parent.Position - myRoot.Position).Magnitude
                if dist <= 500 then
                    table.insert(list, {prompt = d, part = parent, dist = dist})
                end
            end
        elseif d:IsA("BasePart") and isCashObject(d) and isInMyBase(d) then
            local dist = (d.Position - myRoot.Position).Magnitude
            if dist <= 500 then
                table.insert(list, {part = d, dist = dist})
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

local function autoCashCollect()
    local list = autoCashScan()
    local collected = 0
    for _, item in ipairs(list) do
        if item.prompt then
            pcall(function()
                if typeof(fireproximityprompt) == "function" then
                    fireproximityprompt(item.prompt)
                end
            end)
            collected += 1
            task.wait(0.05)
        elseif item.part then
            local root = getRoot()
            if root then
                pcall(function()
                    local orig = root.CFrame
                    root.CFrame = CFrame.new(item.part.Position + Vector3.new(0, 3, 0))
                    task.wait(0.08)
                    root.CFrame = orig
                end)
                collected += 1
            end
        end
    end
    return collected
end

function AutoCash.start()
    AutoCash.token += 1
    local myToken = AutoCash.token
    if AutoCash.active then return end
    AutoCash.active = true
    task.spawn(function()
        while AutoCash.token == myToken and State.autoCashOn do
            task.wait(State.autoCashInterval)
            if AutoCash.token ~= myToken or not State.autoCashOn then break end
            pcall(autoCashCollect)
        end
        AutoCash.active = false
    end)
end
function AutoCash.stop()
    AutoCash.token += 1
    AutoCash.active = false
end

----------------------------------------------------------------------
-- AUTO HIT
----------------------------------------------------------------------

AutoHit = {
    token = 0,
    npcs = {},
    lastScan = 0,
    range = 9999,
    cooldown = 0.08,
    lastHit = 0,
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

local function autoHitFire(tool, npcRoot)
    local char = getChar()
    local root = getRoot()
    if not char or not root or not tool or not npcRoot then return end
    if tool.Parent ~= char then return end
    local handle = tool:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        pcall(function() tool:Activate() end)
        return
    end
    local origCF = handle.CFrame
    local origAnchored = handle.Anchored
    local origCanCollide = handle.CanCollide
    pcall(function()
        handle.Anchored = true
        handle.CanCollide = false
        handle.CFrame = CFrame.new(npcRoot.Position)
    end)
    pcall(function() tool:Activate() end)
    pcall(function()
        if typeof(firetouchinterest) == "function" then
            firetouchinterest(handle, npcRoot, 0)
            task.wait()
            firetouchinterest(handle, npcRoot, 1)
        end
    end)
    task.wait(0.12)
    if handle and handle.Parent then
        pcall(function()
            handle.CFrame = origCF
            handle.Anchored = origAnchored
            handle.CanCollide = origCanCollide
        end)
    end
end

function AutoHit.start()
    AutoHit.token += 1
    local myToken = AutoHit.token
    AutoHit.lastScan = 0
    task.spawn(function()
        while AutoHit.token == myToken and State.autoHitOn do
            if os.clock() - AutoHit.lastScan > 1 then pcall(autoHitScan) end
            local char = getChar()
            local root = getRoot()
            local tool = char and char:FindFirstChildOfClass("Tool")
            if root and tool and tool.Parent == char then
                local now = os.clock()
                if now - AutoHit.lastHit >= AutoHit.cooldown then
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
                        if npcRoot then
                            AutoHit.lastHit = now
                            autoHitFire(tool, npcRoot)
                        end
                    end
                end
            end
            task.wait(0.05)
        end
    end)
end
function AutoHit.stop()
    AutoHit.token += 1
    table.clear(AutoHit.npcs)
    AutoHit.lastScan = 0
end

----------------------------------------------------------------------
-- TIEMPO DE CARGA
----------------------------------------------------------------------

local FastLoad = {conns = {}, token = 0, origPrompt = setmetatable({}, {__mode = "k"}), origTweenCreate = nil}

local function fastLoadLoop(myToken)
    task.spawn(function()
        while FastLoad.token == myToken and State.fastLoadOn do
            local root = getRoot()
            if root then
                for _, d in ipairs(workspace:GetDescendants()) do
                    if d:IsA("ProximityPrompt") then
                        local parentPart = d.Parent
                        if parentPart and parentPart:IsA("BasePart") then
                            local dist = (parentPart.Position - root.Position).Magnitude
                            if dist <= 15 then
                                if FastLoad.origPrompt[d] == nil then
                                    FastLoad.origPrompt[d] = d.HoldDuration
                                end
                                pcall(function() d.HoldDuration = 0 end)
                            end
                        end
                    end
                end
            end
            task.wait(0.25)
        end
    end)
end

function FastLoad.start()
    FastLoad.token += 1
    local myToken = FastLoad.token
    fastLoadLoop(myToken)
    local ok, pps = pcall(function() return game:GetService("ProximityPromptService") end)
    if ok and pps then
        local c = pps.PromptShown:Connect(function(prompt)
            if State.fastLoadOn then
                local root = getRoot()
                local parentPart = prompt.Parent
                if root and parentPart and parentPart:IsA("BasePart") then
                    if (parentPart.Position - root.Position).Magnitude <= 15 then
                        pcall(function() prompt.HoldDuration = 0 end)
                    end
                end
            end
        end)
        table.insert(FastLoad.conns, c)
    end
    if not FastLoad.origTweenCreate then
        FastLoad.origTweenCreate = TweenService.Create
        local origCreate = TweenService.Create
        TweenService.Create = function(self, obj, ti, props)
            if State.fastLoadOn and ti then
                local newTi = TweenInfo.new(0.01, ti.EasingStyle, ti.EasingDirection, ti.RepeatCount, ti.Reverses, ti.DelayTime)
                return origCreate(self, obj, newTi, props)
            end
            return origCreate(self, obj, ti, props)
        end
    end
end

function FastLoad.stop()
    FastLoad.token += 1
    for _, c in ipairs(FastLoad.conns) do pcall(function() c:Disconnect() end) end
    table.clear(FastLoad.conns)
    for prompt, orig in pairs(FastLoad.origPrompt) do
        if prompt and prompt.Parent then
            pcall(function() prompt.HoldDuration = orig end)
        end
    end
    table.clear(FastLoad.origPrompt)
    if FastLoad.origTweenCreate then
        TweenService.Create = FastLoad.origTweenCreate
        FastLoad.origTweenCreate = nil
    end
end

----------------------------------------------------------------------
-- CÓDIGOS
----------------------------------------------------------------------

local Codes = {
    found = {},
    spamToken = 0,
    redeemed = {},
}

local function isSixDigits(str)
    return type(str) == "string" and str:match("^%d%d%d%d%d%d$") ~= nil
end

local function promptMatchesCode(prompt)
    local text = string.lower((prompt.ObjectText or "") .. " " .. (prompt.ActionText or ""))
    return text:find("codigo", 1, true)
        or text:find("código", 1, true)
        or text:find("code", 1, true)
        or text:find("canjear", 1, true)
        or text:find("redeem", 1, true)
end

local function getWorldPos(instance)
    local parent = instance.Parent
    while parent and parent ~= workspace do
        if parent:IsA("BasePart") then
            return string.format("(%.0f, %.0f, %.0f)", parent.Position.X, parent.Position.Y, parent.Position.Z)
        elseif parent:IsA("Model") and parent.PrimaryPart then
            local p = parent.PrimaryPart.Position
            return string.format("(%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
        end
        parent = parent.Parent
    end
    return "?"
end

local function codeScan()
    local list = {}
    local seen = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and promptMatchesCode(d) then
            local code = ((d.ObjectText or "") .. " " .. (d.ActionText or "")):match("%d%d%d%d%d%d")
            if code and not seen[code] then
                seen[code] = true
                table.insert(list, {code = code, pos = getWorldPos(d), obj = d})
            end
        elseif d:IsA("StringValue") and isSixDigits(d.Value) then
            if not seen[d.Value] then
                seen[d.Value] = true
                table.insert(list, {code = d.Value, pos = getWorldPos(d), obj = d})
            end
        elseif (d:IsA("TextLabel") or d:IsA("TextBox") or d:IsA("TextButton")) and isSixDigits(d.Text) then
            if not seen[d.Text] then
                seen[d.Text] = true
                table.insert(list, {code = d.Text, pos = getWorldPos(d), obj = d})
            end
        end
    end
    Codes.found = list
    return list
end

local function tryRedeemCode(code)
    local redeemed = false
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextBox") then
                local n = string.lower(d.Name)
                local ph = string.lower(d.PlaceholderText or "")
                if n:find("code") or n:find("codigo") or n:find("redeem")
                    or n:find("canje") or ph:find("code") or ph:find("codigo")
                    or ph:find("canje") then
                    pcall(function()
                        d.Text = code
                        d:CaptureFocus()
                        d.Text = code
                    end)
                    task.wait(0.15)
                    pcall(function() d:ReleaseFocus(true) end)
                    redeemed = true
                    break
                end
            end
        end
    end
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and promptMatchesCode(d) then
            pcall(function()
                if typeof(fireproximityprompt) == "function" then
                    fireproximityprompt(d)
                end
            end)
        end
    end
    local copy = setclipboard or toclipboard
    if copy then pcall(copy, code) end
    return redeemed
end

function Codes.startSpam(onUpdate)
    Codes.spamToken += 1
    local myToken = Codes.spamToken
    task.spawn(function()
        while Codes.spamToken == myToken and State.spamOn do
            local ok, list = pcall(codeScan)
            if ok and type(list) == "table" then
                for _, item in ipairs(list) do
                    if Codes.spamToken ~= myToken or not State.spamOn then break end
                    if not Codes.redeemed[item.code] then
                        Codes.redeemed[item.code] = true
                        pcall(tryRedeemCode, item.code)
                        if onUpdate then pcall(onUpdate, item.code) end
                        task.wait(0.05)
                    end
                end
            end
            task.wait(0.10)
        end
    end)
end

function Codes.stopSpam()
    Codes.spamToken += 1
end

----------------------------------------------------------------------
-- COORDENADAS
----------------------------------------------------------------------

local Coords = {conn = nil, label = nil, frame = nil, setter = nil, token = 0}

function Coords.start(setter)
    Coords.token += 1
    local myToken = Coords.token
    Coords.setter = setter
    if not Coords.frame then
        local frame = Instance.new("Frame")
        frame.Name = "KH_CoordsHUD"
        frame.AnchorPoint = Vector2.new(1, 1)
        frame.Position = UDim2.new(1, -14, 1, -14)
        frame.Size = UDim2.fromOffset(200, 36)
        frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
        frame.BackgroundTransparency = 0.08
        frame.BorderSizePixel = 0
        frame.Visible = true
        frame.ZIndex = 998
        frame.Parent = gui
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = frame
        local s = Instance.new("UIStroke")
        s.Thickness = 1.5
        s.Color = Color3.fromRGB(140, 10, 10)
        s.Transparency = 0.35
        s.Parent = frame
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.fromOffset(10, 0)
        lbl.Size = UDim2.new(1, -20, 1, 0)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.TextColor3 = Color3.fromRGB(245, 245, 250)
        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        lbl.TextStrokeTransparency = 0
        lbl.Text = "📍 (0, 0, 0)"
        lbl.Parent = frame
        Coords.frame = frame
        Coords.label = lbl
    end
    if Coords.conn then Coords.conn:Disconnect() end
    Coords.conn = RunService.Heartbeat:Connect(function()
        if Coords.token ~= myToken or not State.coordsOn then return end
        local root = getRoot()
        if not root then return end
        local p = root.Position
        local text = string.format("📍 (%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
        if Coords.label then Coords.label.Text = text end
        if Coords.setter then pcall(Coords.setter, text:gsub("📍 ", "")) end
    end)
end

function Coords.stop()
    Coords.token += 1
    if Coords.conn then Coords.conn:Disconnect() Coords.conn = nil end
    if Coords.frame then Coords.frame:Destroy() Coords.frame = nil end
    Coords.label = nil
    Coords.setter = nil
end

----------------------------------------------------------------------
-- PALETA
----------------------------------------------------------------------

local BLACK = Color3.fromRGB(0, 0, 0)
local WHITE = Color3.fromRGB(255, 255, 255)
local BG_DEEP = Color3.fromRGB(8, 8, 12)
local BG_PANEL = Color3.fromRGB(16, 16, 22)
local BG_ROW = Color3.fromRGB(24, 24, 32)
local BG_SUB = Color3.fromRGB(20, 20, 28)
local BG_INPUT = Color3.fromRGB(32, 32, 42)
local RED_TOP = Color3.fromRGB(255, 90, 90)
local RED_BOT = Color3.fromRGB(140, 10, 10)
local RED_DARK = Color3.fromRGB(70, 5, 5)
local RED_GLOW = Color3.fromRGB(255, 130, 130)
local GREEN_TOP = Color3.fromRGB(110, 235, 90)
local GREEN_BOT = Color3.fromRGB(25, 130, 25)
local OFF_COL = Color3.fromRGB(55, 58, 72)
local TEXT_MAIN = Color3.fromRGB(245, 245, 250)
local TEXT_SUB = Color3.fromRGB(155, 160, 175)
local BORDER = Color3.fromRGB(60, 62, 78)
local BORDER_DARK = Color3.fromRGB(38, 40, 52)
local FONT = Enum.Font.GothamBold
local FONT2 = Enum.Font.GothamSemibold

local TAB_COLORS = {
    PRINCIPAL = {top = Color3.fromRGB(110, 235, 90), bot = Color3.fromRGB(25, 130, 25)},
    FARMEO = {top = Color3.fromRGB(100, 220, 180), bot = Color3.fromRGB(15, 110, 90)},
    PVP = {top = Color3.fromRGB(255, 80, 80), bot = Color3.fromRGB(140, 10, 10)},
    UTILIDAD = {top = Color3.fromRGB(255, 140, 60), bot = Color3.fromRGB(150, 60, 0)},
    DISCORD = {top = Color3.fromRGB(150, 110, 255), bot = Color3.fromRGB(70, 30, 160)},
    ADMIN = {top = Color3.fromRGB(255, 60, 60), bot = Color3.fromRGB(120, 0, 0)},
    VIP = {top = Color3.fromRGB(255, 220, 90), bot = Color3.fromRGB(170, 110, 0)},
    CONFIG = {top = Color3.fromRGB(90, 160, 255), bot = Color3.fromRGB(20, 70, 160)},
    TPS = {top = Color3.fromRGB(255, 130, 200), bot = Color3.fromRGB(140, 20, 90)},
}

local function tween(obj, time, props, style)
    local ti = TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local tw = TweenService:Create(obj, ti, props)
    tw:Play()
    return tw
end

local function applyGradient(obj, top, bottom, rot)
    local g = Instance.new("UIGradient")
    g.Rotation = rot or 90
    g.Color = ColorSequence.new(top, bottom)
    g.Parent = obj
    return g
end

local function applyStroke(obj, thickness, color, transparency)
    local s = Instance.new("UIStroke")
    s.Thickness = thickness or 1
    s.Color = color or BORDER
    s.Transparency = transparency or 0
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

local function styleText(obj, size, maxScaled, color, font)
    obj.Font = font or FONT
    obj.TextColor3 = color or TEXT_MAIN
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
    applyCorner(btn, 8)
    applyStroke(btn, 1.5, BORDER, 0.4)
    applyGradient(btn, RED_TOP, RED_BOT)
    btn.Parent = parent
    btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(255, 110, 110)}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = WHITE}) end)
    return btn
end

----------------------------------------------------------------------
-- LOGO VECTORIAL KALYX AFINADO (SIN ASSET ID)
----------------------------------------------------------------------

local function createKalyxLogo(parent, size, position, isButton)
    local holder = Instance.new(isButton and "ImageButton" or "Frame")
    holder.Name = "KalyxLogoHolder"
    holder.Size = size
    holder.Position = position
    holder.BackgroundColor3 = Color3.fromRGB(4, 4, 8)
    holder.BackgroundTransparency = 0
    holder.BorderSizePixel = 0
    holder.ClipsDescendants = true
    holder.Parent = parent
    applyCorner(holder, 10)
    applyStroke(holder, 2, Color3.fromRGB(255, 30, 30), 0.15)

    -- Fondo espacial con nebulosa roja
    local nebula = Instance.new("ImageLabel")
    nebula.Size = UDim2.fromScale(1.4, 1.4)
    nebula.Position = UDim2.fromScale(-0.2, -0.2)
    nebula.BackgroundTransparency = 1
    nebula.Image = "rbxassetid://5028857084"
    nebula.ImageColor3 = Color3.fromRGB(255, 15, 15)
    nebula.ImageTransparency = 0.45
    nebula.ZIndex = 1
    nebula.Parent = holder

    for i = 1, 18 do
        local st = Instance.new("Frame")
        local sz = math.random(1, 2)
        st.Size = UDim2.fromOffset(sz, sz)
        st.Position = UDim2.fromScale(math.random(), math.random())
        st.BackgroundColor3 = i % 4 == 0 and Color3.fromRGB(255, 150, 150) or Color3.fromRGB(255, 255, 255)
        st.BackgroundTransparency = math.random(10, 60) / 100
        st.BorderSizePixel = 0
        st.ZIndex = 2
        st.Parent = holder
        applyCorner(st, sz)
    end

    -- Halo rojo central
    local halo = Instance.new("Frame")
    halo.AnchorPoint = Vector2.new(0.5, 0.5)
    halo.Position = UDim2.fromScale(0.5, 0.5)
    halo.Size = UDim2.fromScale(0.85, 0.85)
    halo.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    halo.BackgroundTransparency = 0.85
    halo.BorderSizePixel = 0
    halo.ZIndex = 2
    halo.Parent = holder
    applyCorner(halo, 999)

    -- BARRA IZQUIERDA INCLINADA (pico superior izquierdo)
    local leftBar = Instance.new("Frame")
    leftBar.AnchorPoint = Vector2.new(0.5, 0.5)
    leftBar.Position = UDim2.fromScale(0.36, 0.42)
    leftBar.Size = UDim2.fromScale(0.13, 0.62)
    leftBar.BackgroundColor3 = WHITE
    leftBar.BorderSizePixel = 0
    leftBar.Rotation = -12
    leftBar.ZIndex = 4
    leftBar.Parent = holder
    applyGradient(leftBar, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 130), 90)

    -- PICO INFERIOR IZQUIERDO (triángulo afilado)
    local leftSpike = Instance.new("Frame")
    leftSpike.AnchorPoint = Vector2.new(0.5, 0.5)
    leftSpike.Position = UDim2.fromScale(0.24, 0.78)
    leftSpike.Size = UDim2.fromScale(0.10, 0.26)
    leftSpike.BackgroundColor3 = WHITE
    leftSpike.BorderSizePixel = 0
    leftSpike.Rotation = 38
    leftSpike.ZIndex = 4
    leftSpike.Parent = holder
    applyGradient(leftSpike, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60), 90)

    -- DIAGONAL SUPERIOR (brazo superior derecho)
    local diagTop = Instance.new("Frame")
    diagTop.AnchorPoint = Vector2.new(0.5, 0.5)
    diagTop.Position = UDim2.fromScale(0.60, 0.34)
    diagTop.Size = UDim2.fromScale(0.44, 0.10)
    diagTop.BackgroundColor3 = WHITE
    diagTop.BorderSizePixel = 0
    diagTop.Rotation = -28
    diagTop.ZIndex = 5
    diagTop.Parent = holder
    applyGradient(diagTop, Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 190, 200), 0)

    -- PICO SUPERIOR DERECHO (extremo afilado)
    local topSpike = Instance.new("Frame")
    topSpike.AnchorPoint = Vector2.new(0.5, 0.5)
    topSpike.Position = UDim2.fromScale(0.78, 0.28)
    topSpike.Size = UDim2.fromScale(0.16, 0.07)
    topSpike.BackgroundColor3 = WHITE
    topSpike.BorderSizePixel = 0
    topSpike.Rotation = -30
    topSpike.ZIndex = 5
    topSpike.Parent = holder
    applyGradient(topSpike, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 80, 80), 0)

    -- DIAGONAL INFERIOR (brazo inferior derecho)
    local diagBot = Instance.new("Frame")
    diagBot.AnchorPoint = Vector2.new(0.5, 0.5)
    diagBot.Position = UDim2.fromScale(0.58, 0.62)
    diagBot.Size = UDim2.fromScale(0.38, 0.12)
    diagBot.BackgroundColor3 = WHITE
    diagBot.BorderSizePixel = 0
    diagBot.Rotation = 32
    diagBot.ZIndex = 5
    diagBot.Parent = holder
    applyGradient(diagBot, Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 180), 0)

    -- PICO INFERIOR DERECHO
    local botSpike = Instance.new("Frame")
    botSpike.AnchorPoint = Vector2.new(0.5, 0.5)
    botSpike.Position = UDim2.fromScale(0.72, 0.72)
    botSpike.Size = UDim2.fromScale(0.12, 0.09)
    botSpike.BackgroundColor3 = WHITE
    botSpike.BorderSizePixel = 0
    botSpike.Rotation = 30
    botSpike.ZIndex = 5
    botSpike.Parent = holder
    applyGradient(botSpike, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70), 0)

    -- LÍNEA ROJA INFERIOR (acento)
    local redLine = Instance.new("Frame")
    redLine.AnchorPoint = Vector2.new(0.5, 0.5)
    redLine.Position = UDim2.fromScale(0.52, 0.80)
    redLine.Size = UDim2.fromScale(0.62, 0.03)
    redLine.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
    redLine.BorderSizePixel = 0
    redLine.ZIndex = 6
    redLine.Parent = holder
    applyCorner(redLine, 2)
    applyGradient(redLine, Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 0, 0), 0)

    -- Brillo superior del logo
    local shine = Instance.new("Frame")
    shine.AnchorPoint = Vector2.new(0.5, 0.5)
    shine.Position = UDim2.fromScale(0.5, 0.18)
    shine.Size = UDim2.fromScale(0.55, 0.02)
    shine.BackgroundColor3 = Color3.fromRGB(255, 100, 100)
    shine.BackgroundTransparency = 0.4
    shine.BorderSizePixel = 0
    shine.ZIndex = 6
    shine.Parent = holder
    applyCorner(shine, 1)

    return holder
end

----------------------------------------------------------------------
-- IDIOMA
----------------------------------------------------------------------

Lang = {
    current = "es",
    file = "KalyxHub_idioma.txt",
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
        ["¡Únete a nuestro discord para mantenerte informado de Kalyx Hub!"] = "Join our Discord to stay up to date with Kalyx Hub!",
        ["COPIAR LINK"] = "COPY LINK",
        ["✓ ¡COPIADO!"] = "✓ COPIED!",
        ["MANTÉN EL LINK"] = "HOLD THE LINK",
        ["Cargando interfaz..."] = "Loading interface...",
        ["Preparando funciones..."] = "Preparing features...",
        ["¡Listo!"] = "Ready!",
        ["Buscando..."] = "Searching...",
        ["Tiempo de Velocidad"] = "Speed Time",
        ["Auto Speed"] = "Auto Speed",
        ["Solo comprables"] = "Shop only",
        ["Cargando recursos..."] = "Loading resources...",
        ["Iniciando núcleo..."] = "Starting core...",
        ["Conectando..."] = "Connecting...",
        ["Tiempo de Carga"] = "Loading Time",
        ["Códigos"] = "Codes",
        ["Principal"] = "Main",
        ["Farmeo"] = "Farming",
        ["TP's"] = "TP's",
        ["Good Mode"] = "Good Mode",
        ["Auto Hit"] = "Auto Hit",
        ["Rango Auto Hit"] = "Auto Hit Range",
        ["Speed Hack"] = "Speed Hack",
        ["Noclip"] = "Noclip",
        ["I.S"] = "Inf Jump",
        ["ESP"] = "ESP",
        ["ESP Pets"] = "ESP Pets",
        ["TP Pets"] = "TP Pets",
        ["BUSCAR CÓDIGOS"] = "SEARCH CODES",
        ["Pulsa BUSCAR CÓDIGOS para escanear el mapa"] = "Tap SEARCH CODES to scan the map",
        ["Escaneando mapa..."] = "Scanning map...",
        ["No se encontraron códigos en el mapa"] = "No codes found on the map",
        ["%d códigos encontrados · toca uno para copiar"] = "%d codes found · tap one to copy",
        ["✓ Código copiado: "] = "✓ Code copied: ",
        ["🔑 CANJEAR"] = "🔑 REDEEM",
        ["📋 COPIAR"] = "📋 COPY",
        ["No se encontró cuadro de canje. Código copiado al portapapeles."] = "No redeem box found. Code copied to clipboard.",
        ["Error al buscar códigos"] = "Error while searching for codes",
        ["✓ Código canjeado: "] = "✓ Code redeemed: ",
        ["Coordenadas"] = "Coordinates",
        ["Dashboard"] = "Dashboard",
        ["Bienvenido de nuevo"] = "Welcome back",
        ["Sesión"] = "Session",
        ["Tiempo en sesión"] = "Session time",
        ["Personaje"] = "Character",
        ["Vida"] = "Health",
        ["Velocidad actual"] = "Current speed",
        ["Posición"] = "Position",
        ["Servidor"] = "Server",
        ["Mundo"] = "Place",
        ["Novedades"] = "What's new",
        ["Rejoin"] = "Rejoin",
        ["Discord"] = "Discord",
        ["Buscar mascota..."] = "Search pet...",
        ["Ninguna mascota coincide con la búsqueda"] = "No pets match search",
        ["Nieve"] = "Snow",
        ["Setas"] = "Mushrooms",
        ["Demonio"] = "Demon",
        ["Hacker"] = "Hacker",
        ["Prehistoria"] = "Prehistoric",
        ["Guardar configuración"] = "Save configuration",
        ["Cargar configuración"] = "Load configuration",
        ["✓ Guardado"] = "✓ Saved",
        ["✓ Cargado"] = "✓ Loaded",
        ["✕ Error"] = "✕ Error",
        ["SPAM"] = "SPAM",
        ["SPAM ACTIVO"] = "SPAM ACTIVE",
        ["Detener SPAM"] = "Stop SPAM",
        ["Canjeados: %d"] = "Redeemed: %d",
        ["Estado"] = "Status",
        ["Esperando..."] = "Waiting...",
        ["Listo"] = "Ready",
        ["Desplegar pestaña"] = "Expand tab",
        ["Activado"] = "Enabled",
        ["Desactivado"] = "Disabled",
        ["Abrir"] = "Open",
        ["Cerrar"] = "Close",
        ["Anti AFK"] = "Anti AFK",
        ["Auto Cash"] = "Auto Cash",
        ["Intervalo Anti AFK"] = "Anti AFK Interval",
        ["Intervalo Auto Cash"] = "Auto Cash Interval",
    },
}

local function T(text)
    if Lang.current == "en" then return Lang.en[text] or text end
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
        if not ok then warn("[KalyxHub] " .. tostring(err)) end
    end
end

pcall(function()
    if isfile(Lang.file) and readfile(Lang.file) == "en" then
        Lang.current = "en"
    end
end)

----------------------------------------------------------------------
-- GUI PRINCIPAL
----------------------------------------------------------------------

local function getGuiParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and typeof(ui) == "Instance" then return ui end
    ok, ui = pcall(function() return game:GetService("CoreGui") end)
    if ok and typeof(ui) == "Instance" then return ui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "KalyxHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

do
    local ok = pcall(function() gui.Parent = getGuiParent() end)
    if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.new(0.5, 0, 0.5, 0)
root.Size = UDim2.fromOffset(560, 360)
root.Parent = gui

local uiScale = Instance.new("UIScale")
uiScale.Parent = root

local function updateScale()
    local vp = gui.AbsoluteSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    uiScale.Scale = math.max(0.42, math.min(1, (vp.X * 0.94) / 560, (vp.Y * 0.9) / 360))
end
updateScale()
track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

local PANEL_W, PANEL_H, BAR_H = 330, 330, 46

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(118, 0)
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.BackgroundColor3 = BG_PANEL
panel.BackgroundTransparency = 0.03
panel.BorderSizePixel = 0
panel.ClipsDescendants = true
panel.Parent = root
applyCorner(panel, 12)
applyStroke(panel, 1.5, RED_BOT, 0.35)

-- 🌌 FONDO ESTRELLADO DEL PANEL
do
    local spaceBg = Instance.new("Frame")
    spaceBg.Name = "SpaceBg"
    spaceBg.Size = UDim2.fromScale(1, 1)
    spaceBg.BackgroundColor3 = Color3.fromRGB(5, 5, 12)
    spaceBg.BackgroundTransparency = 0.05
    spaceBg.BorderSizePixel = 0
    spaceBg.ZIndex = 0
    spaceBg.Parent = panel
    applyCorner(spaceBg, 12)

    local spaceGrad = Instance.new("UIGradient")
    spaceGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 0, 5)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(5, 5, 12)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 0, 8))
    })
    spaceGrad.Rotation = 45
    spaceGrad.Parent = spaceBg

    local nebula = Instance.new("ImageLabel")
    nebula.Size = UDim2.fromScale(1.2, 1.2)
    nebula.Position = UDim2.fromScale(-0.1, -0.1)
    nebula.BackgroundTransparency = 1
    nebula.Image = "rbxassetid://5028857084"
    nebula.ImageColor3 = Color3.fromRGB(255, 25, 25)
    nebula.ImageTransparency = 0.7
    nebula.ZIndex = 1
    nebula.Parent = spaceBg

    for i = 1, 40 do
        local star = Instance.new("Frame")
        local size = math.random(1, 3)
        star.Size = UDim2.fromOffset(size, size)
        star.Position = UDim2.fromScale(math.random(), math.random())
        star.BackgroundColor3 = i % 5 == 0 and Color3.fromRGB(255, 180, 180) or Color3.fromRGB(255, 255, 255)
        star.BackgroundTransparency = math.random(0, 40) / 100
        star.BorderSizePixel = 0
        star.ZIndex = 2
        star.Parent = spaceBg
        applyCorner(star, size)

        task.spawn(function()
            while spaceBg.Parent do
                task.wait(math.random(1, 3))
                if not spaceBg.Parent then break end
                tween(star, 0.6, {BackgroundTransparency = math.random(30, 80) / 100})
                task.wait(0.6)
                if not spaceBg.Parent then break end
                tween(star, 0.6, {BackgroundTransparency = math.random(0, 40) / 100})
            end
        end)
    end
end

local panelGlow = Instance.new("Frame")
panelGlow.Size = UDim2.new(1, -2, 1, -2)
panelGlow.Position = UDim2.fromOffset(1, 1)
panelGlow.BackgroundTransparency = 1
panelGlow.BorderSizePixel = 0
panelGlow.ZIndex = 3
panelGlow.Parent = panel
applyCorner(panelGlow, 11)
applyStroke(panelGlow, 1, RED_DARK, 0.8)

local panelInner = Instance.new("Frame")
panelInner.Size = UDim2.new(1, -6, 1, -6)
panelInner.Position = UDim2.fromOffset(3, 3)
panelInner.BackgroundTransparency = 1
panelInner.BorderSizePixel = 0
panelInner.ZIndex = 3
panelInner.Parent = panel
applyCorner(panelInner, 10)
applyStroke(panelInner, 1, Color3.fromRGB(45, 20, 22), 0.4)

local topbar = Instance.new("Frame")
topbar.Name = "TopBar"
topbar.Size = UDim2.new(1, 0, 0, BAR_H)
topbar.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
topbar.BackgroundTransparency = 0.15
topbar.BorderSizePixel = 0
topbar.ZIndex = 5
topbar.Parent = panel
applyCorner(topbar, 12)
applyGradient(topbar, Color3.fromRGB(65, 16, 20), Color3.fromRGB(20, 22, 30), 0)

local topbarLine = Instance.new("Frame")
topbarLine.Size = UDim2.new(1, 0, 0, 2)
topbarLine.Position = UDim2.new(0, 0, 1, -2)
topbarLine.BackgroundColor3 = RED_TOP
topbarLine.BorderSizePixel = 0
topbarLine.ZIndex = 6
topbarLine.Parent = topbar
applyGradient(topbarLine, RED_TOP, RED_BOT, 0)

-- ✅ LOGO VECTORIAL EN EL ICONO DEL PANEL
local logoBox = createKalyxLogo(topbar, UDim2.fromOffset(34, 34), UDim2.fromOffset(10, 6), false)
logoBox.ZIndex = 6

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(52, 3)
title.Size = UDim2.new(1, -130, 0, 22)
title.Text = "KALYX HUB"
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 6
styleText(title, 17, false, TEXT_MAIN, FONT)
title.Parent = topbar

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.fromOffset(52, 24)
subtitle.Size = UDim2.new(1, -130, 0, 14)
subtitle.Text = "v" .. VERSION .. " · Kalyx"
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 6
styleText(subtitle, 11, false, TEXT_SUB, FONT2)
subtitle.Parent = topbar

local onlineDot = Instance.new("Frame")
onlineDot.AnchorPoint = Vector2.new(1, 0.5)
onlineDot.Position = UDim2.new(1, -76, 0.5, 0)
onlineDot.Size = UDim2.fromOffset(8, 8)
onlineDot.BackgroundColor3 = GREEN_TOP
onlineDot.BorderSizePixel = 0
onlineDot.ZIndex = 6
onlineDot.Parent = topbar
applyCorner(onlineDot, 4)
task.spawn(function()
    while gui.Parent do
        tween(onlineDot, 0.8, {BackgroundTransparency = 0.6})
        task.wait(0.8)
        if not gui.Parent then break end
        tween(onlineDot, 0.8, {BackgroundTransparency = 0})
        task.wait(0.8)
    end
end)

local function makeWindowBtn(text, pos)
    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = pos
    btn.Size = UDim2.fromOffset(28, 28)
    btn.Text = text
    btn.TextColor3 = TEXT_MAIN
    btn.Font = FONT
    btn.TextSize = 16
    btn.ZIndex = 6
    btn.Parent = topbar
    applyCorner(btn, 7)
    applyStroke(btn, 1, BORDER, 0.4)
    btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = RED_TOP, TextColor3 = WHITE}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(40, 43, 55), TextColor3 = TEXT_MAIN}) end)
    return btn
end

local minBtn = makeWindowBtn("-", UDim2.new(1, -44, 0.5, 0))
local closeBtn = makeWindowBtn("X", UDim2.new(1, -10, 0.5, 0))

local searchBar = Instance.new("Frame")
searchBar.Name = "SearchBar"
searchBar.Position = UDim2.fromOffset(118, PANEL_H + 6)
searchBar.Size = UDim2.fromOffset(PANEL_W, 36)
searchBar.BackgroundColor3 = BG_PANEL
searchBar.BackgroundTransparency = 0.03
searchBar.BorderSizePixel = 0
searchBar.Parent = root
applyCorner(searchBar, 10)
applyStroke(searchBar, 1.5, RED_BOT, 0.5)

local searchIcon = Instance.new("TextLabel")
searchIcon.BackgroundTransparency = 1
searchIcon.Position = UDim2.fromOffset(8, 0)
searchIcon.Size = UDim2.fromOffset(22, 36)
searchIcon.Text = "🔍"
styleText(searchIcon, 13, false, RED_TOP, FONT)
searchIcon.Parent = searchBar

local searchBox = Instance.new("TextBox")
searchBox.BackgroundColor3 = BG_INPUT
searchBox.BackgroundTransparency = 0
searchBox.BorderSizePixel = 0
searchBox.Position = UDim2.new(0, 32, 0, 4)
searchBox.Size = UDim2.new(1, -38, 1, -8)
searchBox.Font = FONT2
searchBox.TextSize = 13
searchBox.TextColor3 = TEXT_MAIN
searchBox.PlaceholderColor3 = TEXT_SUB
Lang.bind(function() searchBox.PlaceholderText = T("Filtrar funciones...") end)
searchBox.Text = ""
searchBox.ClearTextOnFocus = false
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.Parent = searchBar
applyCorner(searchBox, 6)
applyStroke(searchBox, 1, BORDER, 0.5)

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.Position = UDim2.fromOffset(6, BAR_H + 8)
scroll.Size = UDim2.new(1, -12, 1, -(BAR_H + 16))
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = RED_TOP
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.ZIndex = 4
scroll.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scroll

local rows = {}
local rowOrder = 0
local currentTab = "PRINCIPAL"
local tabButtons = {}
local tabExpanded = {}

local noResults = Instance.new("TextLabel")
noResults.BackgroundTransparency = 1
noResults.Size = UDim2.new(1, -10, 0, 50)
Lang.bind(function() noResults.Text = T("Sin resultados") end)
noResults.LayoutOrder = 100000
noResults.Visible = false
styleText(noResults, 18, false, TEXT_SUB, FONT2)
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
            if visible and r.isToggleHeader then
            elseif visible and tabExpanded[currentTab] == false then
                visible = false
            end
        end
        r.frame.Visible = visible
    end
    noResults.Visible = searching and matches == 0
    for tab, t in pairs(tabButtons) do
        local active = (tab == currentTab) and not searching
        t.setActive(active)
    end
    scroll.CanvasPosition = Vector2.zero
end

local function registerRow(frame, tab, key, noSearch, isToggleHeader)
    rowOrder += 1
    frame.LayoutOrder = rowOrder
    frame.Parent = scroll
    table.insert(rows, {
        frame = frame,
        tab = tab,
        key = string.lower(key or ""),
        noSearch = noSearch or false,
        isToggleHeader = isToggleHeader or false,
    })
end

local function makeRow(height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, height)
    row.BackgroundColor3 = BG_ROW
    row.BackgroundTransparency = 0.15
    row.BorderSizePixel = 0
    applyCorner(row, 9)
    applyStroke(row, 1, BORDER, 0.35)
    return row
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1
end
local function isMove(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
end

----------------------------------------------------------------------
-- BOTÓN "DESPLEGAR PESTAÑA"
----------------------------------------------------------------------

local tabColorMap = {
    PRINCIPAL = RED_TOP,
    FARMEO = Color3.fromRGB(100, 220, 180),
    PVP = Color3.fromRGB(255, 80, 80),
    UTILIDAD = Color3.fromRGB(255, 140, 60),
    DISCORD = Color3.fromRGB(150, 110, 255),
    ADMIN = Color3.fromRGB(255, 60, 60),
    VIP = Color3.fromRGB(255, 220, 90),
    CONFIG = Color3.fromRGB(90, 160, 255),
    TPS = Color3.fromRGB(255, 130, 200),
}

local function addExpandTabButton(tab, title)
    tabExpanded[tab] = true
    local row = makeRow(56)

    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 4, 1, -12)
    accent.Position = UDim2.fromOffset(0, 6)
    accent.BackgroundColor3 = tabColorMap[tab] or RED_TOP
    accent.BorderSizePixel = 0
    accent.Parent = row
    applyCorner(accent, 2)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(14, 0)
    label.Size = UDim2.new(1, -150, 1, 0)
    label.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() label.Text = T(title) end)
    styleText(label, 16, false, TEXT_MAIN, FONT)
    label.Parent = row

    local stateChip = Instance.new("Frame")
    stateChip.AnchorPoint = Vector2.new(1, 0.5)
    stateChip.Position = UDim2.new(1, -8, 0.5, -12)
    stateChip.Size = UDim2.fromOffset(90, 20)
    stateChip.BackgroundColor3 = GREEN_BOT
    stateChip.BorderSizePixel = 0
    stateChip.Parent = row
    applyCorner(stateChip, 10)
    applyStroke(stateChip, 1, BORDER, 0.4)

    local stateLbl = Instance.new("TextLabel")
    stateLbl.BackgroundTransparency = 1
    stateLbl.Size = UDim2.fromScale(1, 1)
    stateLbl.TextXAlignment = Enum.TextXAlignment.Center
    Lang.bind(function() stateLbl.Text = T("Activado") end)
    styleText(stateLbl, 10, true, TEXT_MAIN, FONT)
    stateLbl.Parent = stateChip

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.AutoButtonColor = false
    toggleBtn.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AnchorPoint = Vector2.new(1, 0.5)
    toggleBtn.Position = UDim2.new(1, -8, 0.5, 12)
    toggleBtn.Size = UDim2.fromOffset(90, 22)
    toggleBtn.Text = "▼"
    styleText(toggleBtn, 12, false, TEXT_MAIN)
    toggleBtn.Parent = row
    applyCorner(toggleBtn, 6)
    applyStroke(toggleBtn, 1, BORDER, 0.5)
    toggleBtn.MouseEnter:Connect(function() tween(toggleBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(70, 75, 95)}) end)
    toggleBtn.MouseLeave:Connect(function() tween(toggleBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(40, 43, 55)}) end)

    local function applyState(expanded)
        tabExpanded[tab] = expanded
        if expanded then
            toggleBtn.Text = "▼"
            stateChip.BackgroundColor3 = GREEN_BOT
            stateLbl.Text = T("Activado")
        else
            toggleBtn.Text = "▶"
            stateChip.BackgroundColor3 = RED_BOT
            stateLbl.Text = T("Desactivado")
        end
        for _, r in ipairs(rows) do
            if r.tab == tab and not r.isToggleHeader then
                r.frame.Visible = expanded
            end
        end
    end

    toggleBtn.Activated:Connect(function()
        applyState(not tabExpanded[tab])
    end)

    registerRow(row, tab, "Desplegar pestaña expand tab " .. tab, true, true)
    return row
end

----------------------------------------------------------------------
-- CONTROLES
----------------------------------------------------------------------

local function addToggleRow(tab, name, alias, onChange)
    local row = makeRow(48)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -96, 1, 0)
    Lang.bind(function() label.Text = T(name) end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = row

    local switch = Instance.new("Frame")
    switch.AnchorPoint = Vector2.new(1, 0.5)
    switch.Position = UDim2.new(1, -10, 0.5, 0)
    switch.Size = UDim2.fromOffset(46, 24)
    switch.BackgroundColor3 = OFF_COL
    switch.BorderSizePixel = 0
    switch.Parent = row
    applyCorner(switch, 12)
    applyStroke(switch, 1, BORDER, 0.5)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(0, 12, 0.5, 0)
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BackgroundColor3 = TEXT_MAIN
    knob.BorderSizePixel = 0
    knob.Parent = switch
    applyCorner(knob, 9)

    local hit = Instance.new("TextButton")
    hit.Text = ""
    hit.BackgroundTransparency = 1
    hit.Size = UDim2.fromScale(1, 1)
    hit.Parent = switch

    local on = false
    local function set(value, silent)
        on = value and true or false
        if on then
            tween(switch, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(knob, 0.16, {Position = UDim2.new(1, -12, 0.5, 0)})
        else
            tween(switch, 0.16, {BackgroundColor3 = OFF_COL})
            tween(knob, 0.16, {Position = UDim2.new(0, 12, 0.5, 0)})
        end
        if not silent then
            local ok, err = pcall(onChange, on)
            if not ok then warn("[KalyxHub] " .. tostring(err)) end
        end
    end
    hit.Activated:Connect(function() set(not on) end)
    set(false, true)
    registerRow(row, tab, name .. " " .. (alias or ""))
    return set
end

local function addSliderRow(tab, name, alias, minV, maxV, default, onChange, decimals, configKey)
    local row = makeRow(70)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 6)
    label.Size = UDim2.new(0.7, -12, 0, 22)
    Lang.bind(function() label.Text = T(name) end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = row

    local valueLabel = Instance.new("TextLabel")
    valueLabel.BackgroundTransparency = 1
    valueLabel.AnchorPoint = Vector2.new(1, 0)
    valueLabel.Position = UDim2.new(1, -12, 0, 4)
    valueLabel.Size = UDim2.new(0.3, 0, 0, 24)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    styleText(valueLabel, 14, false, RED_TOP, FONT)
    valueLabel.Parent = row

    local hit = Instance.new("TextButton")
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.BackgroundTransparency = 1
    hit.Position = UDim2.new(0, 12, 0, 36)
    hit.Size = UDim2.new(1, -24, 0, 26)
    hit.Parent = row

    local trackBar = Instance.new("Frame")
    trackBar.AnchorPoint = Vector2.new(0, 0.5)
    trackBar.Position = UDim2.new(0, 0, 0.5, 0)
    trackBar.Size = UDim2.new(1, 0, 0, 10)
    trackBar.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    trackBar.BorderSizePixel = 0
    trackBar.ZIndex = 1
    applyCorner(trackBar, 5)
    applyStroke(trackBar, 1, BORDER, 0.4)
    trackBar.Parent = hit

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = WHITE
    fill.BorderSizePixel = 0
    fill.ZIndex = 2
    applyCorner(fill, 5)
    applyGradient(fill, RED_TOP, RED_BOT, 0)
    fill.Parent = trackBar

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Size = UDim2.fromOffset(16, 16)
    knob.BackgroundColor3 = TEXT_MAIN
    knob.BorderSizePixel = 0
    applyCorner(knob, 8)
    applyStroke(knob, 2, RED_TOP, 0)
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
            if not ok then warn("[KalyxHub] " .. tostring(err)) end
        end
    end

    local dragging = false
    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            scroll.ScrollingEnabled = false
            tween(knob, 0.1, {Size = UDim2.fromOffset(20, 20)})
            setFromX(input.Position.X)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and isMove(input) then setFromX(input.Position.X) end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and isPress(input) then
            dragging = false
            scroll.ScrollingEnabled = true
            tween(knob, 0.1, {Size = UDim2.fromOffset(16, 16)})
        end
    end))

    if configKey then
        Config.uiRefs[configKey] = {
            set = function(v)
                value = v
                render()
            end
        }
    end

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
    styleText(h, 26, true, TEXT_MAIN, FONT)
    h.Parent = row
    local s = Instance.new("TextLabel")
    s.BackgroundTransparency = 1
    s.Position = UDim2.fromOffset(0, 72)
    s.Size = UDim2.new(1, 0, 0, 40)
    Lang.bind(function() s.Text = T("🚧 PRÓXIMAMENTE...") end)
    styleText(s, 18, true, TEXT_SUB, FONT2)
    s.Parent = row
    registerRow(row, tab, "", true)
end

----------------------------------------------------------------------
-- BOTONES CON SUB-OPCIONES
----------------------------------------------------------------------

local function addToggleWithSliderRow(tab, name, alias, sliderLabel, minV, maxV, defaultSlider, configKey, onToggle, onChangeInterval)
    local row = makeRow(46)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Size = UDim2.new(1, -10, 0, 46)

    local header = Instance.new("Frame")
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 46)
    header.LayoutOrder = 1
    header.Parent = row

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -100, 1, 0)
    Lang.bind(function() label.Text = T(name) end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = header

    local toggle = Instance.new("TextButton")
    toggle.AutoButtonColor = false
    toggle.BackgroundColor3 = OFF_COL
    toggle.BorderSizePixel = 0
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, -10, 0.5, 0)
    toggle.Size = UDim2.fromOffset(46, 24)
    toggle.Text = ""
    toggle.Parent = header
    applyCorner(toggle, 12)
    applyStroke(toggle, 1, BORDER, 0.5)

    local tKnob = Instance.new("Frame")
    tKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    tKnob.Position = UDim2.new(0, 12, 0.5, 0)
    tKnob.Size = UDim2.fromOffset(18, 18)
    tKnob.BackgroundColor3 = TEXT_MAIN
    tKnob.BorderSizePixel = 0
    tKnob.Parent = toggle
    applyCorner(tKnob, 9)

    local sub = Instance.new("Frame")
    sub.Position = UDim2.fromOffset(8, 48)
    sub.Size = UDim2.new(1, -16, 0, 0)
    sub.BackgroundColor3 = BG_SUB
    sub.BackgroundTransparency = 0.1
    sub.BorderSizePixel = 0
    sub.ClipsDescendants = true
    sub.Visible = false
    sub.LayoutOrder = 2
    sub.Parent = row
    applyCorner(sub, 8)
    applyStroke(sub, 1, BORDER, 0.5)

    local subLabel = Instance.new("TextLabel")
    subLabel.BackgroundTransparency = 1
    subLabel.Position = UDim2.fromOffset(10, 4)
    subLabel.Size = UDim2.new(0.7, -10, 0, 18)
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() subLabel.Text = T(sliderLabel) end)
    styleText(subLabel, 11, false, TEXT_MAIN, FONT2)
    subLabel.Parent = sub

    local subValue = Instance.new("TextLabel")
    subValue.BackgroundTransparency = 1
    subValue.AnchorPoint = Vector2.new(1, 0)
    subValue.Position = UDim2.new(1, -10, 0, 4)
    subValue.Size = UDim2.new(0.3, 0, 0, 18)
    subValue.TextXAlignment = Enum.TextXAlignment.Right
    styleText(subValue, 12, false, RED_TOP, FONT)
    subValue.Parent = sub

    local sHit = Instance.new("TextButton")
    sHit.Text = ""
    sHit.AutoButtonColor = false
    sHit.BackgroundTransparency = 1
    sHit.Position = UDim2.new(0, 10, 0, 26)
    sHit.Size = UDim2.new(1, -20, 0, 24)
    sHit.Parent = sub

    local sTrack = Instance.new("Frame")
    sTrack.AnchorPoint = Vector2.new(0, 0.5)
    sTrack.Position = UDim2.new(0, 0, 0.5, 0)
    sTrack.Size = UDim2.new(1, 0, 0, 10)
    sTrack.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    sTrack.BorderSizePixel = 0
    sTrack.Parent = sHit
    applyCorner(sTrack, 5)

    local sFill = Instance.new("Frame")
    sFill.Size = UDim2.new(0, 0, 1, 0)
    sFill.BackgroundColor3 = WHITE
    sFill.BorderSizePixel = 0
    sFill.Parent = sTrack
    applyCorner(sFill, 5)
    applyGradient(sFill, RED_TOP, RED_BOT, 0)

    local sKnob = Instance.new("Frame")
    sKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    sKnob.Size = UDim2.fromOffset(14, 14)
    sKnob.BackgroundColor3 = TEXT_MAIN
    sKnob.BorderSizePixel = 0
    sKnob.Parent = sHit
    applyCorner(sKnob, 7)
    applyStroke(sKnob, 2, RED_TOP, 0)

    local sValue = defaultSlider
    local function formatTime(v)
        if v >= 60 then
            return string.format("%dm %ds", math.floor(v / 60), math.floor(v % 60))
        end
        return string.format("%ds", math.floor(v))
    end
    local function renderS()
        local a = (sValue - minV) / (maxV - minV)
        sFill.Size = UDim2.new(a, 0, 1, 0)
        sKnob.Position = UDim2.new(a, 0, 0.5, 0)
        subValue.Text = formatTime(sValue)
    end
    renderS()

    local function setFromX(x)
        local w = sHit.AbsoluteSize.X
        if w <= 0 then return end
        local a = math.clamp((x - sHit.AbsolutePosition.X) / w, 0, 1)
        local raw = minV + a * (maxV - minV)
        local nv = math.floor(raw + 0.5)
        if nv ~= sValue then
            sValue = nv
            renderS()
            if onChangeInterval then pcall(onChangeInterval, nv) end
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
        if sDragging and isMove(input) then setFromX(input.Position.X) end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if sDragging and isPress(input) then
            sDragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    if configKey then
        Config.uiRefs[configKey] = {
            set = function(v)
                sValue = v
                renderS()
            end
        }
    end

    local SUB_HEIGHT = 56
    local ROW_HEADER = 46
    local ROW_PAD = 8
    local on = false

    local function updateVisibility()
        if on then
            sub.Visible = true
            sub.Size = UDim2.new(1, -16, 0, 0)
            tween(sub, 0.24, {Size = UDim2.new(1, -16, 0, SUB_HEIGHT)})
            tween(row, 0.24, {Size = UDim2.new(1, -10, 0, ROW_HEADER + ROW_PAD + SUB_HEIGHT)})
        else
            tween(sub, 0.2, {Size = UDim2.new(1, -16, 0, 0)})
            local tw = tween(row, 0.22, {Size = UDim2.new(1, -10, 0, ROW_HEADER)})
            tw.Completed:Connect(function()
                if not on then sub.Visible = false end
            end)
        end
    end

    local function set(value, silent)
        on = value and true or false
        if on then
            tween(toggle, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(tKnob, 0.16, {Position = UDim2.new(1, -12, 0.5, 0)})
        else
            tween(toggle, 0.16, {BackgroundColor3 = OFF_COL})
            tween(tKnob, 0.16, {Position = UDim2.new(0, 12, 0.5, 0)})
        end
        if not silent then
            if onToggle then pcall(onToggle, on) end
        end
        updateVisibility()
    end

    toggle.Activated:Connect(function() set(not on) end)
    set(false, true)

    registerRow(row, tab, name .. " " .. (alias or ""))
    return set
end

----------------------------------------------------------------------
-- PESTAÑAS LATERALES
----------------------------------------------------------------------

local function selectTab(tab)
    currentTab = tab
    refresh()
end

local function addTabButton(tab, emoji, text, x, y)
    local col = TAB_COLORS[tab] or TAB_COLORS.PRINCIPAL
    local btn = Instance.new("TextButton")
    btn.Name = "Tab_" .. tab
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.Position = UDim2.fromOffset(x, y)
    btn.Size = UDim2.fromOffset(108, 46)
    btn.Text = ""
    btn.Parent = root
    applyCorner(btn, 9)
    local stroke = applyStroke(btn, 1.5, col.bot, 0.4)
    local grad = applyGradient(btn, col.top, col.bot, 90)
    grad.Transparency = NumberSequence.new(0.15)

    local bar = Instance.new("Frame")
    bar.AnchorPoint = Vector2.new(0, 0.5)
    bar.Position = UDim2.new(0, 0, 0.5, 0)
    bar.Size = UDim2.fromOffset(3, 0)
    bar.BackgroundColor3 = WHITE
    bar.BorderSizePixel = 0
    bar.Parent = btn
    applyCorner(bar, 2)

    local iconLbl = Instance.new("TextLabel")
    iconLbl.BackgroundTransparency = 1
    iconLbl.Position = UDim2.fromOffset(6, 0)
    iconLbl.Size = UDim2.fromOffset(26, 46)
    iconLbl.Text = emoji
    styleText(iconLbl, 18, false, TEXT_MAIN, FONT)
    iconLbl.Parent = btn

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(32, 0)
    lbl.Size = UDim2.new(1, -34, 1, 0)
    lbl.Text = text
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    styleText(lbl, 15, true, TEXT_MAIN, FONT)
    lbl.Parent = btn
    Lang.bind(function() lbl.Text = T(text) end)

    local function setActive(active)
        if active then
            tween(btn, 0.2, {BackgroundTransparency = 0, Size = UDim2.fromOffset(112, 48)})
            grad.Transparency = NumberSequence.new(0)
            stroke.Color = col.top
            stroke.Transparency = 0
            tween(bar, 0.2, {Size = UDim2.fromOffset(3, 30)})
        else
            tween(btn, 0.2, {BackgroundTransparency = 0, Size = UDim2.fromOffset(108, 46)})
            grad.Transparency = NumberSequence.new(0.15)
            stroke.Color = col.bot
            stroke.Transparency = 0.4
            tween(bar, 0.2, {Size = UDim2.fromOffset(3, 0)})
        end
    end

    btn.MouseEnter:Connect(function()
        if currentTab ~= tab then tween(btn, 0.12, {BackgroundTransparency = 0}) end
    end)
    btn.MouseLeave:Connect(function()
        if currentTab ~= tab then tween(btn, 0.12, {BackgroundTransparency = 0.3}) end
    end)

    btn.Activated:Connect(function()
        searchBox.Text = ""
        selectTab(tab)
    end)

    tabButtons[tab] = {btn = btn, setActive = setActive}
    return btn
end

addTabButton("PRINCIPAL", "🏠", "PRINCIPAL", 0, -12)
addTabButton("FARMEO", "🌾", "FARMEO", 0, 40)
addTabButton("PVP", "⚔️", "PVP", 0, 92)
addTabButton("UTILIDAD", "🛠️", "UTILIDAD", 0, 144)
addTabButton("DISCORD", "💬", "DISCORD", 452, -12)
addTabButton("ADMIN", "🔥", "ADMIN", 452, 40)
addTabButton("VIP", "👑", "VIP", 452, 92)
addTabButton("CONFIG", "⚙️", "CONFIG", 452, 144)
addTabButton("TPS", "🌀", "TP's", 452, 196)

----------------------------------------------------------------------
-- ESP JUGADORES
----------------------------------------------------------------------

local ESP = {conn = nil, added = nil, removed = nil, entries = {}, folder = nil, acc = 0}
local function espIsEnemy(plr)
    if plr == LocalPlayer then return false end
    local myTeam = LocalPlayer.Team
    if myTeam and plr.Team == myTeam then return false end
    return true
end
local function espCreate(plr)
    if plr == LocalPlayer or ESP.entries[plr] or not ESP.folder then return end
    local hl = Instance.new("Highlight")
    hl.Name = "KH_ESP_Highlight"
    hl.FillColor = RED_TOP
    hl.FillTransparency = 0.65
    hl.OutlineColor = WHITE
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = false
    hl.Parent = ESP.folder

    local bb = Instance.new("BillboardGui")
    bb.Name = "KH_ESP_Info"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(140, 56)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
    bb.Enabled = false
    bb.Parent = ESP.folder

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 0, 0, 20)
    styleText(nameLbl, 16, true)
    nameLbl.Parent = bb

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Position = UDim2.fromOffset(0, 20)
    distLbl.Size = UDim2.new(1, 0, 0, 16)
    styleText(distLbl, 12, true)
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
    styleText(hpLbl, 11, true)
    hpLbl.Parent = bar

    ESP.entries[plr] = {hl = hl, bb = bb, name = nameLbl, dist = distLbl, fill = fill, hp = hpLbl}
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
            e.fill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 230, 60), frac)
            e.hp.Text = string.format("%d/%d", math.floor(hum.Health + 0.5), math.floor(maxHp + 0.5))
        else
            e.hl.Enabled = false
            e.bb.Enabled = false
        end
    end
end
function ESP.start()
    if ESP.conn then return end
    ESP.folder = Instance.new("Folder")
    ESP.folder.Name = "KH_ESP"
    ESP.folder.Parent = gui
    for _, plr in ipairs(Players:GetPlayers()) do espCreate(plr) end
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
    for plr in pairs(ESP.entries) do espRemove(plr) end
    if ESP.folder then ESP.folder:Destroy() ESP.folder = nil end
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

ESPPets = {
    conn = nil,
    entries = {},
    folder = nil,
    acc = 0,
    scanAcc = 0,
    onlyShop = false,
    searchQuery = "",
    filters = {
        ["comun"] = true, ["poco comun"] = true, ["rara"] = true,
        ["epica"] = true, ["legendaria"] = true, ["mitica"] = true,
        ["secreto"] = true, ["divino"] = true,
    }
}

local RARITY_WORDS = {
    {" poco comun ", "poco comun"}, {" uncommon ", "poco comun"},
    {" legendaria ", "legendaria"}, {" legendario ", "legendaria"}, {" legendary ", "legendaria"},
    {" secreto ", "secreto"}, {" secreta ", "secreto"}, {" secret ", "secreto"},
    {" divino ", "divino"}, {" divina ", "divino"}, {" divine ", "divino"},
    {" mitica ", "mitica"}, {" mitico ", "mitica"}, {" mythic ", "mitica"},
    {" epica ", "epica"}, {" epico ", "epica"}, {" epic ", "epica"},
    {" rara ", "rara"}, {" raro ", "rara"}, {" rare ", "rara"},
    {" comun ", "comun"}, {" common ", "comun"},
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
        if s:find(pair[1], 1, true) then return pair[2] end
    end
    return nil
end

local rarityCache = setmetatable({}, {__mode = "k"})

local function espPetsGetRarity(model)
    if not model then return nil end
    local cached = rarityCache[model]
    if cached then return cached end
    local function inspectInstance(obj)
        local ok, attributes = pcall(function() return obj:GetAttributes() end)
        if ok and type(attributes) == "table" then
            for key, value in pairs(attributes) do
                local found = normalizeRarity(tostring(key)) or normalizeRarity(tostring(value))
                if found then return found end
            end
        end
        if obj:IsA("StringValue") then
            local found = normalizeRarity(obj.Value)
            if found then return found end
        end
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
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
    if result then rarityCache[model] = result end
    return result
end

local function espPetsGetModel(prompt)
    local current = prompt.Parent
    while current and current ~= workspace do
        if current:IsA("Model") then
            if not Players:GetPlayerFromCharacter(current) then return current end
        end
        current = current.Parent
    end
    return nil
end

local function espPetsGetPart(model)
    if not model then return nil end
    if model.PrimaryPart then return model.PrimaryPart end
    local rootPart = model:FindFirstChild("HumanoidRootPart", true)
    if rootPart and rootPart:IsA("BasePart") then return rootPart end
    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("BasePart") then return item end
    end
    return nil
end

local PET_NAME_BLACKLIST = {}
for _, word in ipairs({
    "base", "bases", "shop", "tienda", "sign", "cartel", "calendar",
    "calendario", "button", "boton", "door", "puerta", "portal", "spawn",
    "teleport", "index", "indice", "trade", "rebirth", "renacer",
    "machine", "maquina", "conveyor", "cinta", "pad",
    "design", "diseno", "dise", "belt", "track", "lane", "runway",
    "floor", "suelo", "platform", "plataforma", "stairs", "escalera",
}) do PET_NAME_BLACKLIST[word] = true end

local PET_MAX_SIZE = 80

local function isBlacklistedName(name)
    local s = tostring(name)
    s = s:gsub("(%l)(%u)", "%1 %2")
    s = s:gsub("[_%-%.%d]", " ")
    s = string.lower(s)
    for word in s:gmatch("%a+") do
        if PET_NAME_BLACKLIST[word] then return true end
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
    local ok, size = pcall(function() return model:GetExtentsSize() end)
    if ok and size.Magnitude > PET_MAX_SIZE then return false end
    return true
end

local petCache = {list = {}, time = 0}

local function petsDiscover(force)
    local now = os.clock()
    if not force and now - petCache.time < 2.5 then return petCache.list end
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
            local ok, attributes = pcall(function() return item:GetAttributes() end)
            if ok and type(attributes) == "table" then
                for key, value in pairs(attributes) do
                    if normalizeRarity(tostring(key)) or (type(value) == "string" and normalizeRarity(value)) then
                        candidates[item] = true
                        break
                    end
                end
            end
        end
    end
    local result = {}
    for model in pairs(candidates) do
        if isPetModel(model, myChar) then result[model] = true end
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
                    local ok, size = pcall(function() return child:GetExtentsSize() end)
                    if ok and size.Magnitude <= PET_MAX_SIZE then result[child] = true end
                end
            end
        end
    end
    for model in pairs(result) do
        local parent = model.Parent
        while parent do
            if result[parent] then result[model] = nil break end
            parent = parent.Parent
        end
    end
    petCache.list = result
    petCache.time = now
    return result
end

local TP_BASE_WORDS = { base = true, bases = true, plot = true, plots = true, slot = true, slots = true, home = true, casa = true }
local TP_OWNER_KEYS = { owner = true, ownerid = true, ownername = true, userid = true, player = true }
local TP_PROMPT_BUY = { "compr", "buy", "purchase", "adquir" }
local TP_PROMPT_STEAL = { "robar", "steal", "coger", "recog", "take", "grab", "collect", "saquear", "loot", "pillar", "hurtar" }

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
        local ok, attributes = pcall(function() return current:GetAttributes() end)
        if ok and type(attributes) == "table" then
            for key in pairs(attributes) do
                if TP_OWNER_KEYS[string.lower(tostring(key))] then return false end
            end
        end
        current = current.Parent
    end
    return tpPromptKind(model) == "buy"
end

local function espPetsIsAllowed(model)
    if ESPPets.onlyShop and not tpIsShopPet(model) then return false end
    local q = ESPPets.searchQuery
    if q ~= "" and not string.lower(model.Name):find(q, 1, true) then return false end
    local rarity = espPetsGetRarity(model)
    if rarity then return ESPPets.filters[rarity] == true end
    for _, info in ipairs(rarityNames) do
        if not ESPPets.filters[info.key] then return false end
    end
    return true
end

local function espPetsCreate(model, prompt)
    if not ESPPets.folder or ESPPets.entries[model] then return end
    local part = espPetsGetPart(model)
    if not part then return end
    local bb = Instance.new("BillboardGui")
    bb.Name = "KH_ESP_Pet"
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
    styleText(nameLbl, 16, true)
    nameLbl.Parent = bb
    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Position = UDim2.fromOffset(0, 24)
    distLbl.Size = UDim2.new(1, 0, 0, 20)
    distLbl.Text = "Calculando..."
    styleText(distLbl, 13, true)
    distLbl.Parent = bb
    ESPPets.entries[model] = {gui = bb, name = nameLbl, dist = distLbl, prompt = prompt, part = part}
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
        if not ESPPets.entries[model] and espPetsIsAllowed(model) then espPetsCreate(model, nil) end
    end
    for model in pairs(ESPPets.entries) do
        if not found[model] or not model.Parent or not espPetsIsAllowed(model) then espPetsRemove(model) end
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
            if not part then espPetsRemove(model)
            else
                if entry.part ~= part then entry.part = part entry.gui.Adornee = part end
                local distance = (part.Position - myRoot.Position).Magnitude
                entry.name.Text = "🐾 " .. model.Name
                entry.dist.Text = string.format("%d studs", math.floor(distance + 0.5))
            end
        end
    end
end

function ESPPets.start()
    if ESPPets.conn then return end
    ESPPets.folder = Instance.new("Folder")
    ESPPets.folder.Name = "KH_ESP_Pets"
    ESPPets.folder.Parent = gui
    ESPPets.scanAcc = 0
    ESPPets.acc = 0
    ESPPets.conn = RunService.Heartbeat:Connect(function(dt)
        ESPPets.acc += dt
        ESPPets.scanAcc += dt
        if ESPPets.scanAcc >= 2 then ESPPets.scanAcc = 0 pcall(espPetsScan) end
        if ESPPets.acc >= 0.1 then ESPPets.acc = 0 pcall(espPetsUpdate) end
    end)
    pcall(espPetsScan)
end

function ESPPets.stop()
    if ESPPets.conn then ESPPets.conn:Disconnect() ESPPets.conn = nil end
    for model in pairs(ESPPets.entries) do espPetsRemove(model) end
    if ESPPets.folder then ESPPets.folder:Destroy() ESPPets.folder = nil end
end

----------------------------------------------------------------------
-- SELECTOR ESP PETS
----------------------------------------------------------------------

local function addESPPetsRow()
    local row = makeRow(46)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Size = UDim2.new(1, -10, 0, 46)

    local header = Instance.new("Frame")
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 46)
    header.LayoutOrder = 1
    header.Parent = row

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -140, 1, 0)
    Lang.bind(function() label.Text = T("ESP Pets") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = header

    local expandBtn = Instance.new("TextButton")
    expandBtn.AutoButtonColor = false
    expandBtn.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    expandBtn.BorderSizePixel = 0
    expandBtn.AnchorPoint = Vector2.new(1, 0.5)
    expandBtn.Position = UDim2.new(1, -68, 0, 23)
    expandBtn.Size = UDim2.fromOffset(30, 26)
    expandBtn.Text = "▼"
    styleText(expandBtn, 12, false, TEXT_MAIN)
    expandBtn.Parent = header
    applyCorner(expandBtn, 6)
    applyStroke(expandBtn, 1, BORDER, 0.5)

    local toggle = Instance.new("TextButton")
    toggle.AutoButtonColor = false
    toggle.BackgroundColor3 = OFF_COL
    toggle.BorderSizePixel = 0
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, -10, 0, 23)
    toggle.Size = UDim2.fromOffset(46, 24)
    toggle.Text = ""
    toggle.Parent = header
    applyCorner(toggle, 12)
    applyStroke(toggle, 1, BORDER, 0.5)

    local tKnob = Instance.new("Frame")
    tKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    tKnob.Position = UDim2.new(0, 12, 0.5, 0)
    tKnob.Size = UDim2.fromOffset(18, 18)
    tKnob.BackgroundColor3 = TEXT_MAIN
    tKnob.BorderSizePixel = 0
    tKnob.Parent = toggle
    applyCorner(tKnob, 9)

    local filterPanel = Instance.new("Frame")
    filterPanel.Position = UDim2.fromOffset(8, 48)
    filterPanel.Size = UDim2.new(1, -16, 0, 0)
    filterPanel.BackgroundColor3 = BG_SUB
    filterPanel.BorderSizePixel = 0
    filterPanel.ClipsDescendants = true
    filterPanel.Visible = false
    filterPanel.LayoutOrder = 2
    filterPanel.Parent = row
    applyCorner(filterPanel, 8)
    applyStroke(filterPanel, 1, BORDER, 0.5)

    local searchBox = Instance.new("TextBox")
    searchBox.BackgroundColor3 = BG_INPUT
    searchBox.BorderSizePixel = 0
    searchBox.Position = UDim2.fromOffset(6, 6)
    searchBox.Size = UDim2.new(1, -12, 0, 22)
    searchBox.Font = FONT2
    searchBox.TextSize = 11
    searchBox.TextColor3 = TEXT_MAIN
    searchBox.PlaceholderColor3 = TEXT_SUB
    Lang.bind(function() searchBox.PlaceholderText = T("Buscar mascota...") end)
    searchBox.Text = ""
    searchBox.ClearTextOnFocus = false
    searchBox.Parent = filterPanel
    applyCorner(searchBox, 4)
    applyStroke(searchBox, 1, BORDER, 0.5)

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        ESPPets.searchQuery = string.lower(searchBox.Text)
        if State.espPetsOn then
            pcall(espPetsScan)
            pcall(espPetsUpdate)
        end
    end)

    local filterButtons = {}
    local function renderFilter(info)
        local data = filterButtons[info.key]
        local enabled = ESPPets.filters[info.key]
        data.button.Text = (enabled and "✓ " or "○ ") .. T(info.label)
        if enabled then
            data.grad.Color = ColorSequence.new(Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35))
        else
            data.grad.Color = ColorSequence.new(Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40))
        end
    end

    for i, info in ipairs(rarityNames) do
        local col = (i - 1) % 2
        local line = math.floor((i - 1) / 2)
        local button = Instance.new("TextButton")
        button.AutoButtonColor = false
        button.BackgroundColor3 = WHITE
        button.BorderSizePixel = 0
        button.Position = UDim2.fromOffset(6 + col * 145, 34 + line * 22)
        button.Size = UDim2.fromOffset(137, 20)
        button.Text = ""
        button.TextWrapped = true
        styleText(button, 11, true, TEXT_MAIN, FONT2)
        applyCorner(button, 4)
        applyStroke(button, 1, BORDER, 0.5)
        local grad = applyGradient(button, GREEN_TOP, Color3.fromRGB(25, 90, 35), 90)
        button.Parent = filterPanel
        filterButtons[info.key] = {button = button, grad = grad}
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
    shopToggle.Position = UDim2.fromOffset(6, 126)
    shopToggle.Size = UDim2.new(1, -12, 0, 28)
    Lang.bind(function() shopToggle.Text = "○ " .. T("Solo comprables") end)
    styleText(shopToggle, 12, true, TEXT_MAIN, FONT2)
    applyCorner(shopToggle, 5)
    applyStroke(shopToggle, 1, BORDER, 0.5)
    local shopGrad = applyGradient(shopToggle, Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40), 90)
    shopToggle.Parent = filterPanel

    shopToggle.Activated:Connect(function()
        ESPPets.onlyShop = not ESPPets.onlyShop
        shopToggle.Text = (ESPPets.onlyShop and "✓ " or "○ ") .. T("Solo comprables")
        shopGrad.Color = ESPPets.onlyShop
            and ColorSequence.new(Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35))
            or ColorSequence.new(Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40))
        if State.espPetsOn then
            pcall(espPetsScan)
            pcall(espPetsUpdate)
        end
    end)
    Lang.bind(function()
        shopToggle.Text = (ESPPets.onlyShop and "✓ " or "○ ") .. T("Solo comprables")
    end)

    local expanded = false
    expandBtn.Activated:Connect(function()
        expanded = not expanded
        if expanded then
            filterPanel.Visible = true
            filterPanel.Size = UDim2.new(1, -16, 0, 0)
            tween(filterPanel, 0.22, {Size = UDim2.new(1, -16, 0, 160)})
            tween(row, 0.22, {Size = UDim2.new(1, -10, 0, 46 + 8 + 160 + 6)})
        else
            tween(filterPanel, 0.2, {Size = UDim2.new(1, -16, 0, 0)})
            local tw = tween(row, 0.22, {Size = UDim2.new(1, -10, 0, 46)})
            tw.Completed:Connect(function()
                if not expanded then filterPanel.Visible = false end
            end)
        end
        expandBtn.Text = expanded and "▲" or "▼"
    end)

    local on = false
    local function set(value)
        on = value and true or false
        if on then
            tween(toggle, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(tKnob, 0.16, {Position = UDim2.new(1, -12, 0.5, 0)})
        else
            tween(toggle, 0.16, {BackgroundColor3 = OFF_COL})
            tween(tKnob, 0.16, {Position = UDim2.new(0, 12, 0.5, 0)})
        end
        State.espPetsOn = on
        if on then ESPPets.start() else ESPPets.stop() end
    end
    toggle.Activated:Connect(function() set(not on) end)

    registerRow(row, "UTILIDAD", "ESP Pets mascotas animales rareza comun poco comun rara epica legendaria mitica secreto divino pets common uncommon rare epic legendary mythic secret divine")
end

----------------------------------------------------------------------
-- TP PETS UI
----------------------------------------------------------------------

local TP_VARIANTS = {
    normal = {label = "NORMAL", order = 1, top = Color3.fromRGB(150, 150, 160), bot = Color3.fromRGB(70, 70, 80)},
    oro = {label = "ORO", order = 2, top = Color3.fromRGB(255, 225, 90), bot = Color3.fromRGB(190, 120, 0)},
    diamante = {label = "DIAMANTE", order = 3, top = Color3.fromRGB(140, 240, 255), bot = Color3.fromRGB(20, 130, 200)},
}

local VARIANT_EXACT = {
    ["normal"] = "normal", ["gold"] = "oro", ["golden"] = "oro",
    ["oro"] = "oro", ["dorado"] = "oro", ["dorada"] = "oro",
    ["diamond"] = "diamante", ["diamante"] = "diamante",
}

local RARITY_LABEL = {}
for _, info in ipairs(rarityNames) do RARITY_LABEL[info.key] = info.label end

local function variantExact(value)
    if type(value) ~= "string" then return nil end
    local s = string.lower(value):gsub("^%s+", ""):gsub("%s+$", "")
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
    local ok, attributes = pcall(function() return obj:GetAttributes() end)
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
    if obj:IsA("StringValue") then return variantExact(obj.Value) end
    if obj:IsA("BoolValue") and obj.Value then return variantExact(obj.Name) end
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
    local models = petsDiscover(true)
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

TPFilters = {}
for _, info in ipairs(rarityNames) do TPFilters[info.key] = true end
TPVariantFilters = { normal = true, oro = true, diamante = true }

local TPSearchQuery = ""

local function tpPasses(e)
    if not TPVariantFilters[e.variant] then return false end
    if TPSearchQuery ~= "" and not string.lower(e.name):find(TPSearchQuery, 1, true) then return false end
    if e.rarityKey then return TPFilters[e.rarityKey] == true end
    for _, info in ipairs(rarityNames) do
        if not TPFilters[info.key] then return false end
    end
    return true
end

local function tpBuildEntry(parent, e, order, onClick)
    local variant = TP_VARIANTS[e.variant]
    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = BG_ROW
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 58)
    btn.Text = ""
    btn.LayoutOrder = order
    btn.Parent = parent
    applyCorner(btn, 8)
    applyStroke(btn, 1, BORDER, 0.5)
    btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(45, 20, 22)}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = BG_ROW}) end)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.fromOffset(10, 4)
    nameLbl.Size = UDim2.new(1, -104, 0, 22)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Text = e.name .. (e.number and ("  #" .. e.number) or "")
    styleText(nameLbl, 14, true, TEXT_MAIN, FONT2)
    nameLbl.Parent = btn

    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.Position = UDim2.fromOffset(10, 26)
    infoLbl.Size = UDim2.new(1, -104, 0, 16)
    infoLbl.TextXAlignment = Enum.TextXAlignment.Left
    infoLbl.Text = string.format("Rareza: %s", T(e.rarity or "Rareza ?"))
    styleText(infoLbl, 11, true, TEXT_SUB, FONT2)
    infoLbl.Parent = btn

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Position = UDim2.fromOffset(10, 40)
    distLbl.Size = UDim2.new(1, -104, 0, 14)
    distLbl.TextXAlignment = Enum.TextXAlignment.Left
    distLbl.Text = string.format("Distancia: %d studs", math.floor(e.dist + 0.5))
    styleText(distLbl, 10, true, TEXT_SUB, FONT2)
    distLbl.Parent = btn

    local badge = Instance.new("Frame")
    badge.AnchorPoint = Vector2.new(1, 0.5)
    badge.Position = UDim2.new(1, -8, 0.5, 0)
    badge.Size = UDim2.fromOffset(86, 28)
    badge.BackgroundColor3 = WHITE
    badge.BorderSizePixel = 0
    badge.Parent = btn
    applyCorner(badge, 6)
    applyStroke(badge, 1, BORDER, 0.4)
    applyGradient(badge, variant.top, variant.bot, 90)

    local badgeLbl = Instance.new("TextLabel")
    badgeLbl.BackgroundTransparency = 1
    badgeLbl.Size = UDim2.fromScale(1, 1)
    badgeLbl.Text = T(variant.label)
    styleText(badgeLbl, 12, true, TEXT_MAIN, FONT)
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
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -170, 1, 0)
    Lang.bind(function() label.Text = T("TP Pets") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = header

    local searchBtn = Instance.new("TextButton")
    searchBtn.AutoButtonColor = false
    searchBtn.BackgroundColor3 = RED_TOP
    searchBtn.BorderSizePixel = 0
    searchBtn.AnchorPoint = Vector2.new(1, 0.5)
    searchBtn.Position = UDim2.new(1, -10, 0.5, 0)
    searchBtn.Size = UDim2.fromOffset(96, 30)
    Lang.bind(function() searchBtn.Text = T("BUSCAR") end)
    styleText(searchBtn, 12, true, TEXT_MAIN, FONT)
    searchBtn.Parent = header
    applyCorner(searchBtn, 7)
    applyGradient(searchBtn, RED_TOP, RED_BOT, 90)
    searchBtn.MouseEnter:Connect(function() tween(searchBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(255, 90, 90)}) end)
    searchBtn.MouseLeave:Connect(function() tween(searchBtn, 0.12, {BackgroundColor3 = RED_TOP}) end)

    local expandBtn = Instance.new("TextButton")
    expandBtn.AutoButtonColor = false
    expandBtn.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    expandBtn.BorderSizePixel = 0
    expandBtn.AnchorPoint = Vector2.new(1, 0.5)
    expandBtn.Position = UDim2.new(1, -114, 0.5, 0)
    expandBtn.Size = UDim2.fromOffset(30, 26)
    expandBtn.Text = "▼"
    styleText(expandBtn, 12, false, TEXT_MAIN)
    expandBtn.Parent = header
    applyCorner(expandBtn, 6)
    applyStroke(expandBtn, 1, BORDER, 0.5)

    local filterPanel = Instance.new("Frame")
    filterPanel.Size = UDim2.new(1, 0, 0, 0)
    filterPanel.BackgroundColor3 = BG_SUB
    filterPanel.BorderSizePixel = 0
    filterPanel.ClipsDescendants = true
    filterPanel.Visible = false
    filterPanel.LayoutOrder = 2
    filterPanel.Parent = box
    applyCorner(filterPanel, 8)
    applyStroke(filterPanel, 1, BORDER, 0.5)

    local searchFrame = Instance.new("Frame")
    searchFrame.Size = UDim2.new(1, 0, 0, 32)
    searchFrame.BackgroundColor3 = Color3.fromRGB(28, 26, 38)
    searchFrame.BorderSizePixel = 0
    searchFrame.LayoutOrder = 3
    searchFrame.Parent = box
    applyCorner(searchFrame, 6)
    applyStroke(searchFrame, 1, BORDER, 0.5)

    local searchInput = Instance.new("TextBox")
    searchInput.BackgroundTransparency = 1
    searchInput.Position = UDim2.fromOffset(8, 4)
    searchInput.Size = UDim2.new(1, -16, 1, -8)
    searchInput.Font = FONT2
    searchInput.TextSize = 12
    searchInput.TextColor3 = TEXT_MAIN
    searchInput.PlaceholderColor3 = TEXT_SUB
    Lang.bind(function() searchInput.PlaceholderText = T("Buscar mascota...") end)
    searchInput.Text = ""
    searchInput.ClearTextOnFocus = false
    searchInput.TextXAlignment = Enum.TextXAlignment.Left
    searchInput.Parent = searchFrame

    searchInput:GetPropertyChangedSignal("Text"):Connect(function()
        TPSearchQuery = string.lower(searchInput.Text)
        render()
    end)

    local filterButtons = {}
    local function renderFilter(info)
        local data = filterButtons[info.key]
        local enabled = TPFilters[info.key]
        data.button.Text = (enabled and "✓ " or "○ ") .. T(info.label)
        if enabled then
            data.grad.Color = ColorSequence.new(Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35))
        else
            data.grad.Color = ColorSequence.new(Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40))
        end
    end

    for i, info in ipairs(rarityNames) do
        local col = (i - 1) % 2
        local line = math.floor((i - 1) / 2)
        local button = Instance.new("TextButton")
        button.AutoButtonColor = false
        button.BackgroundColor3 = WHITE
        button.BorderSizePixel = 0
        button.Position = UDim2.fromOffset(6 + col * 145, 6 + line * 22)
        button.Size = UDim2.fromOffset(137, 20)
        button.Text = ""
        button.TextWrapped = true
        styleText(button, 11, true, TEXT_MAIN, FONT2)
        applyCorner(button, 4)
        applyStroke(button, 1, BORDER, 0.5)
        local grad = applyGradient(button, GREEN_TOP, Color3.fromRGB(25, 90, 35), 90)
        button.Parent = filterPanel
        filterButtons[info.key] = {button = button, grad = grad}
        button.Activated:Connect(function()
            TPFilters[info.key] = not TPFilters[info.key]
            renderFilter(info)
            render()
        end)
        Lang.bind(function() renderFilter(info) end)
    end

    local variantRow = Instance.new("Frame")
    variantRow.Position = UDim2.fromOffset(6, 98)
    variantRow.Size = UDim2.new(1, -12, 0, 24)
    variantRow.BackgroundTransparency = 1
    variantRow.Parent = filterPanel

    local variantLabel = Instance.new("TextLabel")
    variantLabel.BackgroundTransparency = 1
    variantLabel.Position = UDim2.fromOffset(0, 0)
    variantLabel.Size = UDim2.fromOffset(58, 24)
    variantLabel.Text = "Variante:"
    variantLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(variantLabel, 11, false, TEXT_SUB, FONT2)
    variantLabel.Parent = variantRow

    local variantOrder = {"normal", "oro", "diamante"}
    local variantNames = { normal = "Normal", oro = "Oro", diamante = "Diamante" }
    for i, vkey in ipairs(variantOrder) do
        local b = Instance.new("TextButton")
        b.AutoButtonColor = false
        b.BackgroundColor3 = WHITE
        b.BorderSizePixel = 0
        b.Position = UDim2.fromOffset(58 + (i - 1) * 88, 0)
        b.Size = UDim2.fromOffset(82, 24)
        b.Text = "✓ " .. variantNames[vkey]
        styleText(b, 11, true, TEXT_MAIN, FONT2)
        b.Parent = variantRow
        applyCorner(b, 4)
        applyStroke(b, 1, BORDER, 0.5)
        local vgrad = applyGradient(b, Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35), 90)

        b.Activated:Connect(function()
            TPVariantFilters[vkey] = not TPVariantFilters[vkey]
            local active = TPVariantFilters[vkey]
            b.Text = (active and "✓ " or "○ ") .. variantNames[vkey]
            vgrad.Color = active
                and ColorSequence.new(Color3.fromRGB(80, 170, 75), Color3.fromRGB(25, 90, 35))
                or ColorSequence.new(Color3.fromRGB(75, 75, 80), Color3.fromRGB(35, 35, 40))
            render()
        end)
    end

    local statusBar = Instance.new("Frame")
    statusBar.Size = UDim2.new(1, 0, 0, 30)
    statusBar.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
    statusBar.BorderSizePixel = 0
    statusBar.LayoutOrder = 4
    statusBar.Parent = box
    applyCorner(statusBar, 8)
    applyStroke(statusBar, 1, BORDER, 0.5)

    local statusDot = Instance.new("Frame")
    statusDot.AnchorPoint = Vector2.new(0, 0.5)
    statusDot.Position = UDim2.fromOffset(10, 0.5)
    statusDot.Size = UDim2.fromOffset(8, 8)
    statusDot.BackgroundColor3 = RED_TOP
    statusDot.BorderSizePixel = 0
    statusDot.Parent = statusBar
    applyCorner(statusDot, 4)

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.fromOffset(24, 0)
    status.Size = UDim2.new(1, -30, 1, 0)
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    styleText(status, 12, true, TEXT_SUB, FONT2)
    status.Parent = statusBar

    local counterLbl = Instance.new("TextLabel")
    counterLbl.BackgroundTransparency = 1
    counterLbl.AnchorPoint = Vector2.new(1, 0.5)
    counterLbl.Position = UDim2.new(1, -10, 0.5, 0)
    counterLbl.Size = UDim2.fromOffset(60, 16)
    counterLbl.TextXAlignment = Enum.TextXAlignment.Right
    counterLbl.Text = "0 / 0"
    styleText(counterLbl, 11, false, RED_TOP, FONT)
    counterLbl.Parent = statusBar

    local statusFn
    local function setStatus(fn)
        statusFn = fn
        status.Text = fn()
    end
    setStatus(function() return T("Pulsa BUSCAR para ver las mascotas del mapa") end)

    local list = Instance.new("Frame")
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.Size = UDim2.new(1, 0, 0, 0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.LayoutOrder = 5
    list.Parent = box

    local listLayoutInner = Instance.new("UIListLayout")
    listLayoutInner.Padding = UDim.new(0, 6)
    listLayoutInner.SortOrder = Enum.SortOrder.LayoutOrder
    listLayoutInner.Parent = list

    local function clearList()
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiButton") then child:Destroy() end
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
        if not lastList then
            counterLbl.Text = "0 / 0"
            return
        end
        local shown = {}
        for _, e in ipairs(lastList) do
            if tpPasses(e) then table.insert(shown, e) end
        end
        counterLbl.Text = string.format("%d / %d", #shown, #lastList)
        if #lastList == 0 then
            setStatus(function() return T("No se ha encontrado ninguna mascota ahora mismo") end)
            return
        end
        if #shown == 0 then
            if TPSearchQuery ~= "" then
                setStatus(function() return T("Ninguna mascota coincide con la búsqueda") end)
                return
            end
            local total = #lastList
            setStatus(function()
                return string.format(T("Ninguna mascota con esos filtros (hay %d en total)"), total)
            end)
            return
        end
        local count, total = #shown, #lastList
        setStatus(function()
            return string.format(T("%d de %d mascotas · toca una para ir"), count, total)
        end)
        for i, e in ipairs(shown) do
            tpBuildEntry(list, e, i, function() teleportTo(e) end)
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
            warn("[KalyxHub] " .. tostring(result))
            return
        end
        lastList = result
        render()
    end

    local expanded = false
    expandBtn.Activated:Connect(function()
        expanded = not expanded
        filterPanel.Visible = expanded
        expandBtn.Text = expanded and "▲" or "▼"
        if expanded then
            filterPanel.Size = UDim2.new(1, 0, 0, 0)
            tween(filterPanel, 0.22, {Size = UDim2.new(1, 0, 0, 128)})
        else
            local tw = tween(filterPanel, 0.2, {Size = UDim2.new(1, 0, 0, 0)})
            tw.Completed:Connect(function()
                if not expanded then filterPanel.Visible = false end
            end)
        end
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
-- CÓDIGOS UI
----------------------------------------------------------------------

local function addCodesRow()
    local box = Instance.new("Frame")
    box.Name = "Codigos"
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
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -190, 1, 0)
    Lang.bind(function() label.Text = T("Códigos") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = header

    local spamBtn = Instance.new("TextButton")
    spamBtn.AutoButtonColor = false
    spamBtn.BackgroundColor3 = RED_TOP
    spamBtn.BorderSizePixel = 0
    spamBtn.AnchorPoint = Vector2.new(1, 0.5)
    spamBtn.Position = UDim2.new(1, -112, 0.5, 0)
    spamBtn.Size = UDim2.fromOffset(70, 30)
    Lang.bind(function() spamBtn.Text = T("SPAM") end)
    styleText(spamBtn, 10, true, TEXT_MAIN, FONT)
    spamBtn.Parent = header
    applyCorner(spamBtn, 7)
    applyGradient(spamBtn, RED_TOP, RED_BOT, 90)

    local scanBtn = Instance.new("TextButton")
    scanBtn.AutoButtonColor = false
    scanBtn.BackgroundColor3 = RED_TOP
    scanBtn.BorderSizePixel = 0
    scanBtn.AnchorPoint = Vector2.new(1, 0.5)
    scanBtn.Position = UDim2.new(1, -10, 0.5, 0)
    scanBtn.Size = UDim2.fromOffset(96, 30)
    Lang.bind(function() scanBtn.Text = T("BUSCAR CÓDIGOS") end)
    styleText(scanBtn, 8, true, TEXT_MAIN, FONT)
    scanBtn.Parent = header
    applyCorner(scanBtn, 7)
    applyGradient(scanBtn, RED_TOP, RED_BOT, 90)
    scanBtn.MouseEnter:Connect(function() tween(scanBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(255, 90, 90)}) end)
    scanBtn.MouseLeave:Connect(function() tween(scanBtn, 0.12, {BackgroundColor3 = RED_TOP}) end)

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Size = UDim2.new(1, 0, 0, 22)
    status.LayoutOrder = 2
    status.TextWrapped = true
    Lang.bind(function() status.Text = T("Pulsa BUSCAR CÓDIGOS para escanear el mapa") end)
    styleText(status, 12, true, TEXT_SUB, FONT2)
    status.Parent = box

    local list = Instance.new("Frame")
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.Size = UDim2.new(1, 0, 0, 0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.LayoutOrder = 3
    list.Parent = box

    local listLayoutInner = Instance.new("UIListLayout")
    listLayoutInner.Padding = UDim.new(0, 6)
    listLayoutInner.SortOrder = Enum.SortOrder.LayoutOrder
    listLayoutInner.Parent = list

    local function clearList()
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiButton") then child:Destroy() end
        end
    end

    local function renderCodes(listData)
        clearList()
        if #listData == 0 then
            status.Text = T("No se encontraron códigos en el mapa")
            return
        end
        status.Text = string.format(T("%d códigos encontrados · toca uno para copiar"), #listData)

        for i, item in ipairs(listData) do
            local btn = Instance.new("TextButton")
            btn.AutoButtonColor = false
            btn.BackgroundColor3 = BG_ROW
            btn.BorderSizePixel = 0
            btn.Size = UDim2.new(1, 0, 0, 68)
            btn.Text = ""
            btn.LayoutOrder = i
            btn.Parent = list
            applyCorner(btn, 8)
            applyStroke(btn, 1, BORDER, 0.5)
            btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(45, 20, 22)}) end)
            btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = BG_ROW}) end)

            local codeLbl = Instance.new("TextLabel")
            codeLbl.BackgroundTransparency = 1
            codeLbl.Position = UDim2.fromOffset(10, 4)
            codeLbl.Size = UDim2.new(1, -160, 0, 22)
            codeLbl.TextXAlignment = Enum.TextXAlignment.Left
            codeLbl.Text = "🔑 " .. item.code
            styleText(codeLbl, 15, true, RED_TOP, FONT)
            codeLbl.Parent = btn

            local posLbl = Instance.new("TextLabel")
            posLbl.BackgroundTransparency = 1
            posLbl.Position = UDim2.fromOffset(10, 26)
            posLbl.Size = UDim2.new(1, -160, 0, 16)
            posLbl.TextXAlignment = Enum.TextXAlignment.Left
            posLbl.Text = "Pos: " .. tostring(item.pos)
            styleText(posLbl, 11, true, TEXT_SUB, FONT2)
            posLbl.Parent = btn

            local copyBtn = Instance.new("TextButton")
            copyBtn.AutoButtonColor = false
            copyBtn.BackgroundColor3 = Color3.fromRGB(80, 170, 75)
            copyBtn.BorderSizePixel = 0
            copyBtn.AnchorPoint = Vector2.new(1, 0.5)
            copyBtn.Position = UDim2.new(1, -8, 0.5, -12)
            copyBtn.Size = UDim2.fromOffset(80, 24)
            Lang.bind(function() copyBtn.Text = T("📋 COPIAR") end)
            styleText(copyBtn, 10, true, TEXT_MAIN, FONT)
            copyBtn.Parent = btn
            applyCorner(copyBtn, 5)
            applyStroke(copyBtn, 1, BORDER, 0.5)

            local redeemBtn = Instance.new("TextButton")
            redeemBtn.AutoButtonColor = false
            redeemBtn.BackgroundColor3 = RED_TOP
            redeemBtn.BorderSizePixel = 0
            redeemBtn.AnchorPoint = Vector2.new(1, 0.5)
            redeemBtn.Position = UDim2.new(1, -8, 0.5, 14)
            redeemBtn.Size = UDim2.fromOffset(80, 24)
            Lang.bind(function() redeemBtn.Text = T("🔑 CANJEAR") end)
            styleText(redeemBtn, 10, true, TEXT_MAIN, FONT)
            redeemBtn.Parent = btn
            applyCorner(redeemBtn, 5)
            applyStroke(redeemBtn, 1, BORDER, 0.5)

            copyBtn.Activated:Connect(function()
                local copy = setclipboard or toclipboard
                if copy then pcall(copy, item.code) end
                status.Text = T("✓ Código copiado: ") .. item.code
            end)

            redeemBtn.Activated:Connect(function()
                local ok, redeemed = pcall(tryRedeemCode, item.code)
                if ok and redeemed then
                    status.Text = T("✓ Código canjeado: ") .. item.code
                else
                    status.Text = T("No se encontró cuadro de canje. Código copiado al portapapeles.")
                end
            end)
        end
    end

    local spamOn = false
    local spamCount = 0

    local function setSpam(value)
        spamOn = value and true or false
        State.spamOn = spamOn
        if spamOn then
            spamBtn.Text = T("Detener SPAM")
            spamBtn.BackgroundColor3 = Color3.fromRGB(40, 100, 60)
            status.Text = T("SPAM ACTIVO")
            Codes.startSpam(function(code)
                spamCount += 1
                status.Text = T("SPAM ACTIVO") .. " · " .. T("Canjeados: %d"):format(spamCount)
            end)
        else
            spamBtn.Text = T("SPAM")
            spamBtn.BackgroundColor3 = RED_TOP
            Codes.stopSpam()
            status.Text = T("Esperando...")
        end
    end

    spamBtn.Activated:Connect(function()
        setSpam(not spamOn)
    end)

    scanBtn.Activated:Connect(function()
        status.Text = T("Escaneando mapa...")
        task.wait()
        local ok, result = pcall(codeScan)
        if not ok then
            status.Text = T("Error al buscar códigos")
            warn("[KalyxHub] Error en codeScan: " .. tostring(result))
            return
        end
        renderCodes(result)
    end)

    registerRow(box, "ADMIN", "Codigos codes codigo canjear redeem 6 digitos spam")
end

----------------------------------------------------------------------
-- DISCORD
----------------------------------------------------------------------

local function addDiscordRow()
    local LINK = DISCORD_LINK
    local row = makeRow(176)
    local message = Instance.new("TextLabel")
    message.BackgroundTransparency = 1
    message.Position = UDim2.fromOffset(12, 10)
    message.Size = UDim2.new(1, -24, 0, 64)
    message.TextWrapped = true
    styleText(message, 14, true, TEXT_MAIN, FONT2)
    message.Parent = row

    local linkBox = Instance.new("TextBox")
    linkBox.Position = UDim2.fromOffset(12, 86)
    linkBox.Size = UDim2.new(1, -24, 0, 34)
    linkBox.BackgroundColor3 = BG_INPUT
    linkBox.BorderSizePixel = 0
    linkBox.ClearTextOnFocus = false
    linkBox.TextEditable = false
    linkBox.Text = LINK
    styleText(linkBox, 13, true, TEXT_MAIN, FONT2)
    linkBox.Parent = row
    applyCorner(linkBox, 6)
    applyStroke(linkBox, 1, BORDER, 0.5)

    local copyBtn = Instance.new("TextButton")
    copyBtn.AutoButtonColor = false
    copyBtn.BackgroundColor3 = RED_TOP
    copyBtn.BorderSizePixel = 0
    copyBtn.Position = UDim2.new(0.5, -95, 0, 130)
    copyBtn.Size = UDim2.fromOffset(190, 36)
    copyBtn.Text = "COPIAR LINK"
    styleText(copyBtn, 13, true, TEXT_MAIN, FONT)
    copyBtn.Parent = row
    applyCorner(copyBtn, 8)
    applyGradient(copyBtn, RED_TOP, RED_BOT, 90)

    local copyText = "COPIAR LINK"
    Lang.bind(function()
        message.Text = T("¡Únete a nuestro discord para mantenerte informado de Kalyx Hub!")
        copyBtn.Text = T(copyText)
    end)

    local token = 0
    copyBtn.Activated:Connect(function()
        local copy = setclipboard or toclipboard
        local ok = false
        if copy then ok = pcall(copy, LINK) end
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
-- IDIOMA ROW
----------------------------------------------------------------------

local function addLanguageRow()
    local row = makeRow(46)
    local expandedHeight = 134

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -64, 1, 0)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = row

    local expandBtn = Instance.new("TextButton")
    expandBtn.AutoButtonColor = false
    expandBtn.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    expandBtn.BorderSizePixel = 0
    expandBtn.AnchorPoint = Vector2.new(1, 0.5)
    expandBtn.Position = UDim2.new(1, -10, 0, 23)
    expandBtn.Size = UDim2.fromOffset(34, 26)
    expandBtn.Text = "▼"
    styleText(expandBtn, 12, false, TEXT_MAIN)
    expandBtn.Parent = row
    applyCorner(expandBtn, 6)
    applyStroke(expandBtn, 1, BORDER, 0.5)

    local options = {}
    for i, info in ipairs({
        {code = "es", name = "Español"},
        {code = "en", name = "English"},
    }) do
        local button = Instance.new("TextButton")
        button.AutoButtonColor = false
        button.BackgroundColor3 = WHITE
        button.BorderSizePixel = 0
        button.Position = UDim2.fromOffset(10, 50 + (i - 1) * 42)
        button.Size = UDim2.new(1, -20, 0, 34)
        button.Text = info.name
        styleText(button, 13, true, TEXT_MAIN, FONT2)
        button.Visible = false
        button.ZIndex = 10
        button.Parent = row
        applyCorner(button, 6)
        applyStroke(button, 1, BORDER, 0.5)
        local grad = applyGradient(button, RED_TOP, RED_BOT, 90)
        options[info.code] = {button = button, grad = grad, name = info.name}
        button.Activated:Connect(function() Lang.set(info.code) end)
    end

    local expanded = false
    expandBtn.Activated:Connect(function()
        expanded = not expanded
        for _, option in pairs(options) do
            option.button.Visible = expanded
        end
        expandBtn.Text = expanded and "▲" or "▼"
        tween(row, 0.22, {Size = UDim2.new(1, -10, 0, expanded and expandedHeight or 46)})
    end)

    Lang.bind(function()
        label.Text = T("Idioma")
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
-- GUARDAR CONFIGURACIÓN
----------------------------------------------------------------------

local function addSaveConfigRow()
    local row = makeRow(56)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -140, 1, 0)
    Lang.bind(function() label.Text = "› " .. T("Guardar configuración") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = row

    local statusLbl = Instance.new("TextLabel")
    statusLbl.BackgroundTransparency = 1
    statusLbl.Position = UDim2.fromOffset(12, 28)
    statusLbl.Size = UDim2.new(1, -140, 0, 18)
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.Text = ""
    styleText(statusLbl, 10, false, TEXT_SUB, FONT2)
    statusLbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -10, 0.5, 0)
    btn.Size = UDim2.fromOffset(110, 32)
    btn.Text = T("GUARDAR")
    styleText(btn, 12, true, TEXT_MAIN, FONT)
    btn.Parent = row
    applyCorner(btn, 7)
    applyStroke(btn, 1.5, BORDER, 0.4)
    applyGradient(btn, GREEN_TOP, GREEN_BOT, 90)
    btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(130, 255, 110)}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = WHITE}) end)

    btn.Activated:Connect(function()
        local ok, msg = saveConfig()
        statusLbl.Text = msg
        statusLbl.TextColor3 = ok and GREEN_TOP or RED_TOP
        btn.Text = ok and "✓" or "✕"
        task.delay(1.2, function()
            btn.Text = T("GUARDAR")
        end)
    end)

    registerRow(row, "CONFIG", "Guardar configuracion save config settings")
end

----------------------------------------------------------------------
-- SPEED HACK CON TIMER
----------------------------------------------------------------------

local function addSpeedHackRowWithTimer()
    local row = makeRow(46)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Size = UDim2.new(1, -10, 0, 46)

    local header = Instance.new("Frame")
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 46)
    header.LayoutOrder = 1
    header.Parent = row

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -100, 1, 0)
    Lang.bind(function() label.Text = T("Speed Hack") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = header

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = OFF_COL
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -10, 0, 23)
    btn.Size = UDim2.fromOffset(46, 24)
    btn.Text = ""
    btn.Parent = header
    applyCorner(btn, 12)
    applyStroke(btn, 1, BORDER, 0.5)

    local bKnob = Instance.new("Frame")
    bKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    bKnob.Position = UDim2.new(0, 12, 0.5, 0)
    bKnob.Size = UDim2.fromOffset(18, 18)
    bKnob.BackgroundColor3 = TEXT_MAIN
    bKnob.BorderSizePixel = 0
    bKnob.Parent = btn
    applyCorner(bKnob, 9)

    local subContainer = Instance.new("Frame")
    subContainer.Position = UDim2.fromOffset(8, 48)
    subContainer.Size = UDim2.new(1, -16, 0, 0)
    subContainer.BackgroundTransparency = 1
    subContainer.ClipsDescendants = true
    subContainer.Visible = false
    subContainer.LayoutOrder = 2
    subContainer.Parent = row

    local subLayout = Instance.new("UIListLayout")
    subLayout.Padding = UDim.new(0, 6)
    subLayout.SortOrder = Enum.SortOrder.LayoutOrder
    subLayout.Parent = subContainer

    local subTitle = Instance.new("TextLabel")
    subTitle.BackgroundTransparency = 1
    subTitle.Size = UDim2.new(1, 0, 0, 16)
    subTitle.LayoutOrder = 1
    subTitle.Text = "↳ Speed Hack"
    subTitle.TextXAlignment = Enum.TextXAlignment.Left
    styleText(subTitle, 11, false, RED_TOP, FONT2)
    subTitle.Parent = subContainer

    local timerRow = Instance.new("Frame")
    timerRow.Size = UDim2.new(1, 0, 0, 40)
    timerRow.BackgroundColor3 = BG_SUB
    timerRow.BorderSizePixel = 0
    timerRow.LayoutOrder = 2
    timerRow.Parent = subContainer
    applyCorner(timerRow, 7)
    applyStroke(timerRow, 1, BORDER, 0.5)

    local timerLabel = Instance.new("TextLabel")
    timerLabel.BackgroundTransparency = 1
    timerLabel.Position = UDim2.fromOffset(10, 0)
    timerLabel.Size = UDim2.new(1, -70, 1, 0)
    timerLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(timerLabel, 12, false, TEXT_MAIN, FONT2)
    timerLabel.Parent = timerRow
    Lang.bind(function() timerLabel.Text = T("Tiempo de Velocidad") end)

    local timerBtn = Instance.new("TextButton")
    timerBtn.AutoButtonColor = false
    timerBtn.BackgroundColor3 = OFF_COL
    timerBtn.BorderSizePixel = 0
    timerBtn.AnchorPoint = Vector2.new(1, 0.5)
    timerBtn.Position = UDim2.new(1, -8, 0.5, 0)
    timerBtn.Size = UDim2.fromOffset(40, 22)
    timerBtn.Text = ""
    timerBtn.Parent = timerRow
    applyCorner(timerBtn, 11)
    applyStroke(timerBtn, 1, BORDER, 0.5)

    local timerKnob = Instance.new("Frame")
    timerKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    timerKnob.Position = UDim2.new(0, 11, 0.5, 0)
    timerKnob.Size = UDim2.fromOffset(16, 16)
    timerKnob.BackgroundColor3 = TEXT_MAIN
    timerKnob.BorderSizePixel = 0
    timerKnob.Parent = timerBtn
    applyCorner(timerKnob, 8)

    local sliderRow = Instance.new("Frame")
    sliderRow.Size = UDim2.new(1, 0, 0, 58)
    sliderRow.BackgroundColor3 = BG_SUB
    sliderRow.BorderSizePixel = 0
    sliderRow.LayoutOrder = 3
    sliderRow.Parent = subContainer
    applyCorner(sliderRow, 7)
    applyStroke(sliderRow, 1, BORDER, 0.5)

    local sLabel = Instance.new("TextLabel")
    sLabel.BackgroundTransparency = 1
    sLabel.Position = UDim2.fromOffset(10, 4)
    sLabel.Size = UDim2.new(0.7, -10, 0, 18)
    sLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(sLabel, 11, false, TEXT_MAIN, FONT2)
    sLabel.Parent = sliderRow
    Lang.bind(function() sLabel.Text = T("Tiempo de Velocidad") end)

    local sValueLabel = Instance.new("TextLabel")
    sValueLabel.BackgroundTransparency = 1
    sValueLabel.AnchorPoint = Vector2.new(1, 0)
    sValueLabel.Position = UDim2.new(1, -10, 0, 4)
    sValueLabel.Size = UDim2.new(0.3, 0, 0, 18)
    sValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    sValueLabel.Text = "2.00s"
    styleText(sValueLabel, 12, false, RED_TOP, FONT)
    sValueLabel.Parent = sliderRow

    local sHit = Instance.new("TextButton")
    sHit.Text = ""
    sHit.AutoButtonColor = false
    sHit.BackgroundTransparency = 1
    sHit.Position = UDim2.new(0, 10, 0, 26)
    sHit.Size = UDim2.new(1, -20, 0, 24)
    sHit.Parent = sliderRow

    local sTrack = Instance.new("Frame")
    sTrack.AnchorPoint = Vector2.new(0, 0.5)
    sTrack.Position = UDim2.new(0, 0, 0.5, 0)
    sTrack.Size = UDim2.new(1, 0, 0, 10)
    sTrack.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    sTrack.BorderSizePixel = 0
    sTrack.Parent = sHit
    applyCorner(sTrack, 5)

    local sFill = Instance.new("Frame")
    sFill.Size = UDim2.new(0, 0, 1, 0)
    sFill.BackgroundColor3 = WHITE
    sFill.BorderSizePixel = 0
    sFill.Parent = sTrack
    applyCorner(sFill, 5)
    applyGradient(sFill, RED_TOP, RED_BOT, 0)

    local sKnob = Instance.new("Frame")
    sKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    sKnob.Size = UDim2.fromOffset(14, 14)
    sKnob.BackgroundColor3 = TEXT_MAIN
    sKnob.BorderSizePixel = 0
    sKnob.Parent = sHit
    applyCorner(sKnob, 7)
    applyStroke(sKnob, 2, RED_TOP, 0)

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
        if sDragging and isMove(input) then setFromX(input.Position.X) end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if sDragging and isPress(input) then
            sDragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    local autoSliderRow = Instance.new("Frame")
    autoSliderRow.Size = UDim2.new(1, 0, 0, 58)
    autoSliderRow.BackgroundColor3 = BG_SUB
    autoSliderRow.BorderSizePixel = 0
    autoSliderRow.LayoutOrder = 4
    autoSliderRow.Parent = subContainer
    applyCorner(autoSliderRow, 7)
    applyStroke(autoSliderRow, 1, BORDER, 0.5)

    local aLabel = Instance.new("TextLabel")
    aLabel.BackgroundTransparency = 1
    aLabel.Position = UDim2.fromOffset(10, 4)
    aLabel.Size = UDim2.new(0.7, -10, 0, 18)
    aLabel.TextXAlignment = Enum.TextXAlignment.Left
    styleText(aLabel, 11, false, TEXT_MAIN, FONT2)
    aLabel.Parent = autoSliderRow
    Lang.bind(function() aLabel.Text = T("Auto Speed") end)

    local aValueLabel = Instance.new("TextLabel")
    aValueLabel.BackgroundTransparency = 1
    aValueLabel.AnchorPoint = Vector2.new(1, 0)
    aValueLabel.Position = UDim2.new(1, -10, 0, 4)
    aValueLabel.Size = UDim2.new(0.3, 0, 0, 18)
    aValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    aValueLabel.Text = "1.00s"
    styleText(aValueLabel, 12, false, RED_TOP, FONT)
    aValueLabel.Parent = autoSliderRow

    local aHit = Instance.new("TextButton")
    aHit.Text = ""
    aHit.AutoButtonColor = false
    aHit.BackgroundTransparency = 1
    aHit.Position = UDim2.new(0, 10, 0, 26)
    aHit.Size = UDim2.new(1, -20, 0, 24)
    aHit.Parent = autoSliderRow

    local aTrack = Instance.new("Frame")
    aTrack.AnchorPoint = Vector2.new(0, 0.5)
    aTrack.Position = UDim2.new(0, 0, 0.5, 0)
    aTrack.Size = UDim2.new(1, 0, 0, 10)
    aTrack.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
    aTrack.BorderSizePixel = 0
    aTrack.Parent = aHit
    applyCorner(aTrack, 5)

    local aFill = Instance.new("Frame")
    aFill.Size = UDim2.new(0, 0, 1, 0)
    aFill.BackgroundColor3 = WHITE
    aFill.BorderSizePixel = 0
    aFill.Parent = aTrack
    applyCorner(aFill, 5)
    applyGradient(aFill, RED_TOP, RED_BOT, 0)

    local aKnob = Instance.new("Frame")
    aKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    aKnob.Size = UDim2.fromOffset(14, 14)
    aKnob.BackgroundColor3 = TEXT_MAIN
    aKnob.BorderSizePixel = 0
    aKnob.Parent = aHit
    applyCorner(aKnob, 7)
    applyStroke(aKnob, 2, RED_TOP, 0)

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
        if aDragging and isMove(input) then setFromXA(input.Position.X) end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if aDragging and isPress(input) then
            aDragging = false
            scroll.ScrollingEnabled = true
        end
    end))

    local SUB_HEIGHT = 16 + 6 + 40 + 6 + 58 + 6 + 58
    local ROW_HEADER = 46
    local ROW_PAD = 8
    local speedOn = false

    local function updateVisibility()
        if speedOn then
            subContainer.Visible = true
            subContainer.Size = UDim2.new(1, -16, 0, 0)
            tween(subContainer, 0.24, {Size = UDim2.new(1, -16, 0, SUB_HEIGHT)})
            tween(row, 0.24, {Size = UDim2.new(1, -10, 0, ROW_HEADER + ROW_PAD + SUB_HEIGHT)})
        else
            tween(subContainer, 0.2, {Size = UDim2.new(1, -16, 0, 0)})
            local tw = tween(row, 0.22, {Size = UDim2.new(1, -10, 0, ROW_HEADER)})
            tw.Completed:Connect(function()
                if not speedOn then subContainer.Visible = false end
            end)
        end
    end

    local function setSpeed(value)
        speedOn = value and true or false
        if speedOn then
            tween(btn, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(bKnob, 0.16, {Position = UDim2.new(1, -12, 0.5, 0)})
        else
            tween(btn, 0.16, {BackgroundColor3 = OFF_COL})
            tween(bKnob, 0.16, {Position = UDim2.new(0, 12, 0.5, 0)})
        end
        State.speedOn = speedOn
        if speedOn then
            Speed.start()
        else
            Speed.stop()
            if State.speedTimerOn then
                State.speedTimerOn = false
                tween(timerBtn, 0.16, {BackgroundColor3 = OFF_COL})
                tween(timerKnob, 0.16, {Position = UDim2.new(0, 11, 0.5, 0)})
                SpeedTimer.stop()
            end
        end
        updateVisibility()
    end

    btn.Activated:Connect(function() setSpeed(not speedOn) end)

    local timerOn = false
    local function setTimer(value)
        timerOn = value and true or false
        if timerOn then
            tween(timerBtn, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(timerKnob, 0.16, {Position = UDim2.new(1, -11, 0.5, 0)})
        else
            tween(timerBtn, 0.16, {BackgroundColor3 = OFF_COL})
            tween(timerKnob, 0.16, {Position = UDim2.new(0, 11, 0.5, 0)})
        end
        State.speedTimerOn = timerOn
        if timerOn then
            if not State.speedOn then setSpeed(true) end
            SpeedTimer.start()
        else
            SpeedTimer.stop()
        end
    end
    timerBtn.Activated:Connect(function() setTimer(not timerOn) end)

    setSpeed(false)
    registerRow(row, "UTILIDAD", "Speed Hack velocidad speed")
end

----------------------------------------------------------------------
-- COORDENADAS ROW
----------------------------------------------------------------------

local function addCoordsRow()
    local row = makeRow(48)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -100, 1, 0)
    Lang.bind(function() label.Text = T("Coordenadas") end)
    label.TextXAlignment = Enum.TextXAlignment.Left
    styleText(label, 14, false, TEXT_MAIN, FONT2)
    label.Parent = row

    local coordsLbl = Instance.new("TextLabel")
    coordsLbl.BackgroundTransparency = 1
    coordsLbl.Position = UDim2.fromOffset(118, 0)
    coordsLbl.Size = UDim2.new(1, -170, 1, 0)
    coordsLbl.TextXAlignment = Enum.TextXAlignment.Right
    coordsLbl.Text = ""
    styleText(coordsLbl, 11, false, RED_TOP, FONT)
    coordsLbl.Parent = row

    local switch = Instance.new("Frame")
    switch.AnchorPoint = Vector2.new(1, 0.5)
    switch.Position = UDim2.new(1, -10, 0.5, 0)
    switch.Size = UDim2.fromOffset(46, 24)
    switch.BackgroundColor3 = OFF_COL
    switch.BorderSizePixel = 0
    switch.Parent = row
    applyCorner(switch, 12)
    applyStroke(switch, 1, BORDER, 0.5)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(0, 12, 0.5, 0)
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BackgroundColor3 = TEXT_MAIN
    knob.BorderSizePixel = 0
    knob.Parent = switch
    applyCorner(knob, 9)

    local hit = Instance.new("TextButton")
    hit.Text = ""
    hit.BackgroundTransparency = 1
    hit.Size = UDim2.fromScale(1, 1)
    hit.Parent = switch

    local on = false
    local function set(value, silent)
        on = value and true or false
        if on then
            tween(switch, 0.16, {BackgroundColor3 = GREEN_TOP})
            tween(knob, 0.16, {Position = UDim2.new(1, -12, 0.5, 0)})
        else
            tween(switch, 0.16, {BackgroundColor3 = OFF_COL})
            tween(knob, 0.16, {Position = UDim2.new(0, 12, 0.5, 0)})
        end
        State.coordsOn = on
        if not silent then
            if on then
                Coords.start(function(text)
                    coordsLbl.Text = text
                end)
            else
                Coords.stop()
                coordsLbl.Text = ""
            end
        end
    end

    hit.Activated:Connect(function() set(not on) end)
    set(false, true)
    registerRow(row, "UTILIDAD", "Coordenadas coords posicion position xyz")
end

----------------------------------------------------------------------
-- PRINCIPAL
----------------------------------------------------------------------

local function addPrincipalDashboard()
    local startTime = os.clock()
    local container = Instance.new("Frame")
    container.Name = "Dashboard"
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.Size = UDim2.new(1, -10, 0, 0)
    container.AutomaticSize = Enum.AutomaticSize.Y
    container.Parent = scroll

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = container

    local headerRow = Instance.new("Frame")
    headerRow.Size = UDim2.new(1, 0, 0, 40)
    headerRow.BackgroundTransparency = 1
    headerRow.LayoutOrder = 1
    headerRow.Parent = container

    local dashTitle = Instance.new("TextLabel")
    dashTitle.BackgroundTransparency = 1
    dashTitle.Position = UDim2.fromOffset(4, 4)
    dashTitle.Size = UDim2.new(1, -110, 0, 28)
    dashTitle.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() dashTitle.Text = T("Dashboard") end)
    styleText(dashTitle, 22, false, TEXT_MAIN, FONT)
    dashTitle.Parent = headerRow

    local statusChip = Instance.new("Frame")
    statusChip.AnchorPoint = Vector2.new(1, 0.5)
    statusChip.Position = UDim2.new(1, -4, 0.5, 0)
    statusChip.Size = UDim2.fromOffset(96, 22)
    statusChip.BackgroundColor3 = Color3.fromRGB(40, 20, 22)
    statusChip.BorderSizePixel = 0
    statusChip.Parent = headerRow
    applyCorner(statusChip, 11)
    applyStroke(statusChip, 1, RED_BOT, 0.4)

    local chipDot = Instance.new("Frame")
    chipDot.AnchorPoint = Vector2.new(0, 0.5)
    chipDot.Position = UDim2.fromOffset(8, 0.5)
    chipDot.Size = UDim2.fromOffset(6, 6)
    chipDot.BackgroundColor3 = GREEN_TOP
    chipDot.BorderSizePixel = 0
    chipDot.Parent = statusChip
    applyCorner(chipDot, 3)

    local chipLbl = Instance.new("TextLabel")
    chipLbl.BackgroundTransparency = 1
    chipLbl.Position = UDim2.fromOffset(18, 0)
    chipLbl.Size = UDim2.new(1, -22, 1, 0)
    chipLbl.TextXAlignment = Enum.TextXAlignment.Left
    chipLbl.Text = "ACTIVO"
    styleText(chipLbl, 10, true, GREEN_TOP, FONT)
    chipLbl.Parent = statusChip

    task.spawn(function()
        while gui.Parent and container.Parent do
            tween(chipDot, 0.6, {BackgroundTransparency = 0.6})
            task.wait(0.6)
            if not gui.Parent or not container.Parent then break end
            tween(chipDot, 0.6, {BackgroundTransparency = 0})
            task.wait(0.6)
        end
    end)

    local welcome = Instance.new("Frame")
    welcome.Size = UDim2.new(1, 0, 0, 88)
    welcome.BackgroundColor3 = Color3.fromRGB(24, 20, 36)
    welcome.BorderSizePixel = 0
    welcome.LayoutOrder = 2
    welcome.Parent = container
    applyCorner(welcome, 10)
    applyStroke(welcome, 1, Color3.fromRGB(90, 80, 140), 0.4)
    applyGradient(welcome, Color3.fromRGB(40, 25, 60), Color3.fromRGB(20, 18, 30), 90)

    local glowLine = Instance.new("Frame")
    glowLine.Size = UDim2.new(0.5, 0, 0, 1)
    glowLine.Position = UDim2.new(0.25, 0, 0, 0)
    glowLine.BackgroundColor3 = Color3.fromRGB(140, 120, 220)
    glowLine.BackgroundTransparency = 0.3
    glowLine.BorderSizePixel = 0
    glowLine.Parent = welcome

    local avatar = Instance.new("Frame")
    avatar.Position = UDim2.fromOffset(14, 16)
    avatar.Size = UDim2.fromOffset(56, 56)
    avatar.BackgroundColor3 = Color3.fromRGB(60, 50, 95)
    avatar.BorderSizePixel = 0
    avatar.Parent = welcome
    applyCorner(avatar, 28)
    applyStroke(avatar, 2, Color3.fromRGB(160, 140, 240), 0.3)

    local avatarFace = Instance.new("TextLabel")
    avatarFace.BackgroundTransparency = 1
    avatarFace.Size = UDim2.fromScale(1, 1)
    avatarFace.Text = "🙂"
    styleText(avatarFace, 28, true, TEXT_MAIN)
    avatarFace.Parent = avatar

    local welcomeTxt = Instance.new("TextLabel")
    welcomeTxt.BackgroundTransparency = 1
    welcomeTxt.Position = UDim2.fromOffset(84, 12)
    welcomeTxt.Size = UDim2.new(1, -96, 0, 14)
    welcomeTxt.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() welcomeTxt.Text = T("Bienvenido de nuevo") end)
    styleText(welcomeTxt, 10, false, Color3.fromRGB(180, 175, 200), FONT2)
    welcomeTxt.Parent = welcome

    local userName = Instance.new("TextLabel")
    userName.BackgroundTransparency = 1
    userName.Position = UDim2.fromOffset(84, 26)
    userName.Size = UDim2.new(1, -96, 0, 26)
    userName.TextXAlignment = Enum.TextXAlignment.Left
    userName.Text = LocalPlayer.DisplayName
    styleText(userName, 19, false, TEXT_MAIN, FONT)
    userName.Parent = welcome

    local badges = Instance.new("Frame")
    badges.BackgroundTransparency = 1
    badges.Position = UDim2.fromOffset(84, 56)
    badges.Size = UDim2.new(1, -96, 0, 18)
    badges.Parent = welcome

    local function makeBadge(text, color, x, width)
        local b = Instance.new("Frame")
        b.Position = UDim2.fromOffset(x, 0)
        b.Size = UDim2.fromOffset(width or 80, 18)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Parent = badges
        applyCorner(b, 4)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.fromScale(1, 1)
        l.Text = text
        styleText(l, 9, true, TEXT_MAIN, FONT)
        l.Parent = b
        return b
    end
    makeBadge("Kalyx Hub", Color3.fromRGB(80, 60, 140), 0, 82)
    makeBadge(EXECUTOR, Color3.fromRGB(40, 100, 60), 86, math.max(60, #EXECUTOR * 8 + 16))
    makeBadge("v" .. VERSION, Color3.fromRGB(120, 60, 40), 86 + math.max(60, #EXECUTOR * 8 + 16) + 4, 50)

    local discordCard = Instance.new("Frame")
    discordCard.Size = UDim2.new(1, 0, 0, 60)
    discordCard.BackgroundColor3 = Color3.fromRGB(24, 20, 36)
    discordCard.BorderSizePixel = 0
    discordCard.LayoutOrder = 3
    discordCard.Parent = container
    applyCorner(discordCard, 10)
    applyStroke(discordCard, 1, Color3.fromRGB(90, 80, 140), 0.4)

    local discordIcon = Instance.new("TextLabel")
    discordIcon.BackgroundTransparency = 1
    discordIcon.Position = UDim2.fromOffset(10, 10)
    discordIcon.Size = UDim2.fromOffset(40, 40)
    discordIcon.Text = "💬"
    styleText(discordIcon, 22, true, TEXT_MAIN)
    discordIcon.Parent = discordCard

    local discordTitle = Instance.new("TextLabel")
    discordTitle.BackgroundTransparency = 1
    discordTitle.Position = UDim2.fromOffset(54, 10)
    discordTitle.Size = UDim2.new(1, -160, 0, 18)
    discordTitle.TextXAlignment = Enum.TextXAlignment.Left
    discordTitle.Text = "Kalyx Discord"
    styleText(discordTitle, 13, false, TEXT_MAIN, FONT2)
    discordTitle.Parent = discordCard

    local discordSub = Instance.new("TextLabel")
    discordSub.BackgroundTransparency = 1
    discordSub.Position = UDim2.fromOffset(54, 28)
    discordSub.Size = UDim2.new(1, -160, 0, 14)
    discordSub.TextXAlignment = Enum.TextXAlignment.Left
    discordSub.Text = "Updates, keys, support"
    styleText(discordSub, 10, false, TEXT_SUB, FONT2)
    discordSub.Parent = discordCard

    local copyInviteBtn = Instance.new("TextButton")
    copyInviteBtn.AutoButtonColor = false
    copyInviteBtn.BackgroundColor3 = Color3.fromRGB(90, 120, 255)
    copyInviteBtn.BorderSizePixel = 0
    copyInviteBtn.AnchorPoint = Vector2.new(1, 0.5)
    copyInviteBtn.Position = UDim2.new(1, -10, 0.5, 0)
    copyInviteBtn.Size = UDim2.fromOffset(96, 26)
    Lang.bind(function() copyInviteBtn.Text = T("Copiar invitación") end)
    styleText(copyInviteBtn, 9, true, TEXT_MAIN, FONT)
    copyInviteBtn.Parent = discordCard
    applyCorner(copyInviteBtn, 6)

    copyInviteBtn.Activated:Connect(function()
        local copy = setclipboard or toclipboard
        if copy then pcall(copy, DISCORD_LINK) end
        copyInviteBtn.Text = "✓ Copiado"
        task.delay(1.2, function()
            copyInviteBtn.Text = T("Copiar invitación")
        end)
    end)

    local quickRow = Instance.new("Frame")
    quickRow.Size = UDim2.new(1, 0, 0, 44)
    quickRow.BackgroundTransparency = 1
    quickRow.LayoutOrder = 4
    quickRow.Parent = container

    local quickLayout = Instance.new("UIListLayout")
    quickLayout.FillDirection = Enum.FillDirection.Horizontal
    quickLayout.Padding = UDim.new(0, 6)
    quickLayout.SortOrder = Enum.SortOrder.LayoutOrder
    quickLayout.Parent = quickRow

    local function makeQuickBtn(text, width, onClick)
        local btn = Instance.new("TextButton")
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = Color3.fromRGB(30, 26, 44)
        btn.BorderSizePixel = 0
        btn.Size = UDim2.fromOffset(width, 44)
        btn.Text = text
        styleText(btn, 11, true, TEXT_MAIN, FONT2)
        btn.Parent = quickRow
        applyCorner(btn, 8)
        applyStroke(btn, 1, BORDER, 0.4)
        btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(45, 40, 65)}) end)
        btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(30, 26, 44)}) end)
        btn.Activated:Connect(onClick)
        return btn
    end

    makeQuickBtn("🔄 " .. T("Rejoin"), 96, function()
        local ts = game:GetService("TeleportService")
        pcall(function() ts:Teleport(game.PlaceId, LocalPlayer) end)
    end)

    local session = Instance.new("Frame")
    session.Size = UDim2.new(1, 0, 0, 240)
    session.BackgroundColor3 = Color3.fromRGB(18, 16, 26)
    session.BorderSizePixel = 0
    session.LayoutOrder = 5
    session.Parent = container
    applyCorner(session, 10)
    applyStroke(session, 1, BORDER, 0.4)
    applyGradient(session, Color3.fromRGB(26, 22, 38), Color3.fromRGB(16, 14, 22), 90)

    local sessionGlow = Instance.new("Frame")
    sessionGlow.Size = UDim2.new(0.5, 0, 0, 1)
    sessionGlow.Position = UDim2.new(0.25, 0, 0, 0)
    sessionGlow.BackgroundColor3 = RED_TOP
    sessionGlow.BackgroundTransparency = 0.3
    sessionGlow.BorderSizePixel = 0
    sessionGlow.Parent = session

    local sessionTitle = Instance.new("TextLabel")
    sessionTitle.BackgroundTransparency = 1
    sessionTitle.Position = UDim2.fromOffset(10, 8)
    sessionTitle.Size = UDim2.new(1, -20, 0, 18)
    sessionTitle.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() sessionTitle.Text = "◷ " .. T("Sesión") end)
    styleText(sessionTitle, 12, false, Color3.fromRGB(180, 175, 200), FONT)
    sessionTitle.Parent = session

    local grid = Instance.new("Frame")
    grid.BackgroundTransparency = 1
    grid.Position = UDim2.fromOffset(8, 30)
    grid.Size = UDim2.new(1, -16, 0, 204)
    grid.Parent = session

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.5, -4, 0, 46)
    gridLayout.CellPadding = UDim2.new(0, 8, 0, 6)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = grid

    local function makeCell(order, icon, label, initial, accent)
        local cell = Instance.new("Frame")
        cell.BackgroundColor3 = Color3.fromRGB(28, 24, 40)
        cell.BorderSizePixel = 0
        cell.LayoutOrder = order
        cell.Parent = grid
        applyCorner(cell, 6)
        applyStroke(cell, 1, BORDER, 0.5)

        local accentBar = Instance.new("Frame")
        accentBar.Size = UDim2.new(0, 3, 1, -8)
        accentBar.Position = UDim2.fromOffset(0, 4)
        accentBar.BackgroundColor3 = accent or RED_TOP
        accentBar.BorderSizePixel = 0
        accentBar.Parent = cell

        local ic = Instance.new("TextLabel")
        ic.BackgroundTransparency = 1
        ic.Position = UDim2.fromOffset(10, 4)
        ic.Size = UDim2.fromOffset(18, 16)
        ic.Text = icon
        styleText(ic, 11, false, TEXT_MAIN)
        ic.Parent = cell

        local lb = Instance.new("TextLabel")
        lb.BackgroundTransparency = 1
        lb.Position = UDim2.fromOffset(30, 4)
        lb.Size = UDim2.new(1, -34, 0, 16)
        lb.TextXAlignment = Enum.TextXAlignment.Left
        lb.Text = label
        styleText(lb, 9, true, TEXT_SUB, FONT2)
        lb.Parent = cell

        local vl = Instance.new("TextLabel")
        vl.BackgroundTransparency = 1
        vl.Position = UDim2.fromOffset(10, 22)
        vl.Size = UDim2.new(1, -14, 0, 20)
        vl.TextXAlignment = Enum.TextXAlignment.Left
        vl.Text = initial
        styleText(vl, 14, false, TEXT_MAIN, FONT)
        vl.Parent = cell

        return vl
    end

    local valTime = makeCell(1, "⏱", T("Tiempo en sesión"), "0m 0s", Color3.fromRGB(90, 160, 255))
    local valChar = makeCell(2, "🧍", T("Personaje"), LocalPlayer.DisplayName, Color3.fromRGB(110, 235, 90))
    local valHp = makeCell(3, "❤", T("Vida"), "100/100", Color3.fromRGB(255, 90, 90))
    local valSpd = makeCell(4, "🏃", T("Velocidad actual"), "16", Color3.fromRGB(255, 160, 80))
    local valPos = makeCell(5, "📍", T("Posición"), "(0, 0, 0)", Color3.fromRGB(180, 100, 255))
    local valWorld = makeCell(6, "🌍", T("Mundo"), tostring(game.PlaceId), Color3.fromRGB(100, 200, 220))
    local valExec = makeCell(7, "⚙", "Ejecutor", EXECUTOR, Color3.fromRGB(255, 200, 90))
    local valPing = makeCell(8, "📡", "Ping", "—", Color3.fromRGB(255, 130, 130))

    task.spawn(function()
        while gui.Parent and container.Parent do
            local elapsed = math.floor(os.clock() - startTime)
            local mins = math.floor(elapsed / 60)
            local secs = elapsed % 60
            valTime.Text = string.format("%dm %ds", mins, secs)
            local hum = getHumanoid()
            local root = getRoot()
            if hum and root then
                valHp.Text = string.format("%d/%d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
                valSpd.Text = string.format("%.0f", hum.WalkSpeed)
                valPos.Text = string.format("(%.0f, %.0f, %.0f)", root.Position.X, root.Position.Y, root.Position.Z)
            else
                valHp.Text = "—"
                valSpd.Text = "—"
                valPos.Text = "—"
            end
            valWorld.Text = tostring(game.PlaceId):sub(1, 10)
            valExec.Text = EXECUTOR
            pcall(function()
                valPing.Text = tostring(math.floor(LocalPlayer:GetNetworkPing() * 1000)) .. " ms"
            end)
            task.wait(1)
        end
    end)

    local whatsNew = Instance.new("Frame")
    whatsNew.Size = UDim2.new(1, 0, 0, 0)
    whatsNew.BackgroundColor3 = Color3.fromRGB(18, 16, 26)
    whatsNew.BorderSizePixel = 0
    whatsNew.AutomaticSize = Enum.AutomaticSize.Y
    whatsNew.LayoutOrder = 6
    whatsNew.Parent = container
    applyCorner(whatsNew, 10)
    applyStroke(whatsNew, 1, BORDER, 0.4)

    local whatsTitle = Instance.new("TextLabel")
    whatsTitle.BackgroundTransparency = 1
    whatsTitle.Position = UDim2.fromOffset(10, 8)
    whatsTitle.Size = UDim2.new(1, -20, 0, 18)
    whatsTitle.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() whatsTitle.Text = "✦ " .. T("Novedades") end)
    styleText(whatsTitle, 12, false, Color3.fromRGB(180, 175, 200), FONT)
    whatsTitle.Parent = whatsNew

    local newsList = Instance.new("Frame")
    newsList.BackgroundTransparency = 1
    newsList.Position = UDim2.fromOffset(8, 30)
    newsList.Size = UDim2.new(1, -16, 0, 0)
    newsList.AutomaticSize = Enum.AutomaticSize.Y
    newsList.Parent = whatsNew

    local newsLayout = Instance.new("UIListLayout")
    newsLayout.Padding = UDim.new(0, 4)
    newsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    newsLayout.Parent = newsList

    local NEWS = {
        {tag = "NEW", color = Color3.fromRGB(40, 140, 70), title = "v1.8.0 · Logo vectorial afinado", detail = "La K de Kalyx ahora es más fiel a la imagen original."},
        {tag = "NEW", color = Color3.fromRGB(40, 140, 70), title = "v1.8.0 · Auto Cash solo en tu base", detail = "Solo recolecta dinero dentro de tu propia base, no en otras."},
        {tag = "FIX", color = Color3.fromRGB(120, 80, 200), title = "v1.8.0 · Guardado al cerrar", detail = "La configuración se guarda automáticamente al cerrar el script."},
        {tag = "NEW", color = Color3.fromRGB(40, 140, 70), title = "v1.8.0 · Pantalla de carga futurista", detail = "Animación mejorada con anillos, HUD y logo animado."},
    }

    for i, item in ipairs(NEWS) do
        local itemFrame = Instance.new("Frame")
        itemFrame.BackgroundColor3 = Color3.fromRGB(26, 22, 38)
        itemFrame.BorderSizePixel = 0
        itemFrame.Size = UDim2.new(1, 0, 0, 24)
        itemFrame.LayoutOrder = i
        itemFrame.Parent = newsList
        applyCorner(itemFrame, 5)
        applyStroke(itemFrame, 1, BORDER, 0.5)

        local tag = Instance.new("Frame")
        tag.Position = UDim2.fromOffset(4, 4)
        tag.Size = UDim2.fromOffset(36, 16)
        tag.BackgroundColor3 = item.color
        tag.BorderSizePixel = 0
        tag.Parent = itemFrame
        applyCorner(tag, 3)

        local tagTxt = Instance.new("TextLabel")
        tagTxt.BackgroundTransparency = 1
        tagTxt.Size = UDim2.fromScale(1, 1)
        tagTxt.Text = item.tag
        styleText(tagTxt, 8, true, TEXT_MAIN, FONT)
        tagTxt.Parent = tag

        local txt = Instance.new("TextLabel")
        txt.BackgroundTransparency = 1
        txt.Position = UDim2.fromOffset(44, 0)
        txt.Size = UDim2.new(1, -52, 0, 24)
        txt.TextXAlignment = Enum.TextXAlignment.Left
        txt.Text = item.title
        styleText(txt, 10, false, TEXT_MAIN, FONT2)
        txt.Parent = itemFrame

        local arrow = Instance.new("TextLabel")
        arrow.BackgroundTransparency = 1
        arrow.AnchorPoint = Vector2.new(1, 0.5)
        arrow.Position = UDim2.new(1, -4, 0.5, 0)
        arrow.Size = UDim2.fromOffset(12, 24)
        arrow.Text = "▸"
        styleText(arrow, 12, true, TEXT_SUB, FONT)
        arrow.Parent = itemFrame

        local detail = Instance.new("TextLabel")
        detail.BackgroundTransparency = 1
        detail.Position = UDim2.fromOffset(10, 28)
        detail.Size = UDim2.new(1, -20, 0, 0)
        detail.TextXAlignment = Enum.TextXAlignment.Left
        detail.TextWrapped = true
        detail.Text = item.detail
        detail.Visible = false
        styleText(detail, 10, false, TEXT_SUB, FONT2)
        detail.Parent = itemFrame

        local expanded = false
        local clickBtn = Instance.new("TextButton")
        clickBtn.BackgroundTransparency = 1
        clickBtn.Size = UDim2.fromScale(1, 1)
        clickBtn.Text = ""
        clickBtn.Parent = itemFrame
        clickBtn.ZIndex = 5

        clickBtn.Activated:Connect(function()
            expanded = not expanded
            if expanded then
                detail.Visible = true
                local detailHeight = math.max(40, #item.detail / 3)
                tween(itemFrame, 0.2, {Size = UDim2.new(1, 0, 0, 28 + detailHeight)})
                detail.Size = UDim2.new(1, -20, 0, detailHeight - 4)
                arrow.Text = "▾"
            else
                tween(itemFrame, 0.2, {Size = UDim2.new(1, 0, 0, 24)})
                arrow.Text = "▸"
                task.wait(0.2)
                if not expanded then detail.Visible = false end
            end
        end)
    end

    registerRow(container, "PRINCIPAL", "Dashboard principal welcome back bienvenido sesion session novedades whatsnew", true)
end

----------------------------------------------------------------------
-- TP'S
----------------------------------------------------------------------

local function teleportToCoords(x, y, z)
    local char = getChar()
    local root = getRoot()
    if not char or not root then return false end
    local target = Vector3.new(x, y, z)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    local ok = pcall(function() char:PivotTo(CFrame.new(target)) end)
    if not ok then
        local rot = root.CFrame - root.CFrame.Position
        root.CFrame = CFrame.new(target) * rot
    end
    return true
end

local function addTPCard(icon, name, coords, accent, alias)
    local card = Instance.new("Frame")
    card.Name = "TP_" .. name
    card.Size = UDim2.new(1, -10, 0, 64)
    card.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
    card.BorderSizePixel = 0
    card.Parent = scroll
    applyCorner(card, 10)
    applyStroke(card, 1, Color3.fromRGB(80, 70, 120), 0.4)
    applyGradient(card, Color3.fromRGB(34, 26, 50), Color3.fromRGB(20, 16, 28), 90)

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 3, 1, -12)
    accentBar.Position = UDim2.fromOffset(0, 6)
    accentBar.BackgroundColor3 = accent
    accentBar.BorderSizePixel = 0
    accentBar.Parent = card
    applyCorner(accentBar, 2)

    local iconBox = Instance.new("Frame")
    iconBox.Position = UDim2.fromOffset(14, 12)
    iconBox.Size = UDim2.fromOffset(40, 40)
    iconBox.BackgroundColor3 = Color3.fromRGB(40, 32, 58)
    iconBox.BorderSizePixel = 0
    iconBox.Parent = card
    applyCorner(iconBox, 20)
    applyStroke(iconBox, 1.5, accent, 0.4)

    local iconLbl = Instance.new("TextLabel")
    iconLbl.BackgroundTransparency = 1
    iconLbl.Size = UDim2.fromScale(1, 1)
    iconLbl.Text = icon
    styleText(iconLbl, 20, true, TEXT_MAIN)
    iconLbl.Parent = iconBox

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.fromOffset(64, 10)
    nameLbl.Size = UDim2.new(1, -150, 0, 20)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    Lang.bind(function() nameLbl.Text = T(name) end)
    styleText(nameLbl, 15, false, TEXT_MAIN, FONT)
    nameLbl.Parent = card

    local coordsLbl = Instance.new("TextLabel")
    coordsLbl.BackgroundTransparency = 1
    coordsLbl.Position = UDim2.fromOffset(64, 30)
    coordsLbl.Size = UDim2.new(1, -150, 0, 16)
    coordsLbl.TextXAlignment = Enum.TextXAlignment.Left
    coordsLbl.Text = string.format("X: %.0f · Y: %.0f · Z: %.0f", coords[1], coords[2], coords[3])
    styleText(coordsLbl, 10, false, TEXT_SUB, FONT2)
    coordsLbl.Parent = card

    local btn = Instance.new("TextButton")
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = WHITE
    btn.BorderSizePixel = 0
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -12, 0.5, 0)
    btn.Size = UDim2.fromOffset(72, 34)
    btn.Text = "IR"
    styleText(btn, 12, true, TEXT_MAIN, FONT)
    btn.Parent = card
    applyCorner(btn, 7)
    applyStroke(btn, 1.5, BORDER, 0.4)
    applyGradient(btn, accent, Color3.fromRGB(20, 15, 30), 90)
    btn.MouseEnter:Connect(function() tween(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(255, 130, 130)}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, {BackgroundColor3 = WHITE}) end)

    btn.Activated:Connect(function()
        local ok = teleportToCoords(coords[1], coords[2], coords[3])
        btn.Text = ok and "✓" or "✕"
        task.delay(1.2, function() btn.Text = "IR" end)
    end)

    registerRow(card, "TPS", name .. " " .. (alias or ""))
end

----------------------------------------------------------------------
-- CONTENIDO DE LAS PESTAÑAS
----------------------------------------------------------------------

addExpandTabButton("PRINCIPAL", "PRINCIPAL")
addPrincipalDashboard()

addExpandTabButton("FARMEO", "FARMEO")
addToggleWithSliderRow(
    "FARMEO", "Auto Cash", "recolectar dinero mascotas cash",
    "Intervalo Auto Cash", 15, 600, State.autoCashInterval, "autoCashInterval",
    function(on)
        State.autoCashOn = on
        if on then AutoCash.start() else AutoCash.stop() end
    end,
    function(v)
        State.autoCashInterval = v
        if State.autoCashOn then
            AutoCash.stop()
            AutoCash.start()
        end
    end
)

addExpandTabButton("PVP", "PVP")
addToggleRow("PVP", "Good Mode", "god vida", function(on)
    State.goodOn = on
    if on then Good.start() else Good.stop() end
end)
addToggleRow("PVP", "Auto Hit", "ataque npc", function(on)
    State.autoHitOn = on
    if on then AutoHit.start() else AutoHit.stop() end
end)
addSliderRow("PVP", "Rango Auto Hit", "range rango alcance autohit", 5, 9999, AutoHit.range, function(v)
    AutoHit.range = v
end, 0, "autoHitRange")

addExpandTabButton("UTILIDAD", "UTILIDAD")
addToggleRow("UTILIDAD", "Noclip", "atravesar", function(on)
    State.noclipOn = on
    if on then Noclip.start() else Noclip.stop() end
end)
addSpeedHackRowWithTimer()
addSliderRow("UTILIDAD", "Velocidad", "speed velocidad", 16, 200, State.speedValue, function(v)
    State.speedValue = v
end, 0, "speedValue")
addToggleRow("UTILIDAD", "Salto", "jump saltar altura", function(on)
    State.jumpOn = on
    if on then Jump.start() else Jump.stop() end
end)
addSliderRow("UTILIDAD", "Fuerza de Salto", "jump saltar altura power", 50, 300, State.jumpValue, function(v)
    State.jumpValue = v
end, 0, "jumpValue")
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
end, 0, "flySpeed")
addToggleRow("UTILIDAD", "ESP", "enemigos jugadores vida distancia", function(on)
    State.espOn = on
    if on then ESP.start() else ESP.stop() end
end)
addESPPetsRow()
addCoordsRow()
addToggleWithSliderRow(
    "UTILIDAD", "Anti AFK", "afk inactivo anti afk mover",
    "Intervalo Anti AFK", 30, 300, State.antiAfkInterval, "antiAfkInterval",
    function(on)
        State.antiAfkOn = on
        if on then AntiAFK.start() else AntiAFK.stop() end
    end,
    function(v)
        State.antiAfkInterval = v
        if State.antiAfkOn then
            AntiAFK.stop()
            AntiAFK.start()
        end
    end
)

addExpandTabButton("DISCORD", "DISCORD")
addDiscordRow()

addExpandTabButton("ADMIN", "ADMIN")
addTPPetsRow()
addCodesRow()

addExpandTabButton("VIP", "VIP")
addToggleRow("VIP", "Tiempo de Carga", "loading time fast load skip skip timer", function(on)
    State.fastLoadOn = on
    if on then FastLoad.start() else FastLoad.stop() end
end)

addExpandTabButton("CONFIG", "CONFIG")
addLanguageRow()
addSaveConfigRow()

addExpandTabButton("TPS", "TP's")
addTPCard("❄️", "Nieve", {-34, 5, 1567}, Color3.fromRGB(140, 220, 255), "nieve snow bioma")
addTPCard("🍄", "Setas", {-58, 12, 1954}, Color3.fromRGB(255, 120, 120), "setas mushroom bioma")
addTPCard("👹", "Demonio", {-912, 246, 2989}, Color3.fromRGB(255, 60, 60), "demonio demon bioma")
addTPCard("💻", "Hacker", {-94, 247, 3296}, Color3.fromRGB(90, 255, 150), "hacker bioma")
addTPCard("🦖", "Prehistoria", {-89, 10, 4479}, Color3.fromRGB(255, 200, 90), "prehistoria prehistoric bioma")

track(searchBox:GetPropertyChangedSignal("Text"):Connect(refresh))

pcall(function()
    if loadConfig() then
        refreshUIFromConfig()
    end
end)

----------------------------------------------------------------------
-- MINIMIZAR / CERRAR / MOVER
----------------------------------------------------------------------

local minimized = false
local bodyItems = {panel, searchBar}
for _, t in pairs(tabButtons) do
    table.insert(bodyItems, t.btn)
end

local iconBtn = createKalyxLogo(root, UDim2.fromOffset(52, 46), UDim2.fromOffset(118, 0), true)
iconBtn.Name = "MinimizedIcon"
iconBtn.Visible = false

local panelPositionBeforeMinimize = panel.Position

local function setMinimized(value)
    minimized = value
    if minimized then panelPositionBeforeMinimize = panel.Position end
    for _, item in ipairs(bodyItems) do item.Visible = not minimized end
    iconBtn.Visible = minimized
    if minimized then
        tween(iconBtn, 0.18, {Size = UDim2.fromOffset(46, 42)})
    else
        tween(iconBtn, 0.18, {Size = UDim2.fromOffset(52, 46)})
        panel.Position = panelPositionBeforeMinimize
    end
end

minBtn.Activated:Connect(function() setMinimized(true) end)

do
    local pressing = false
    local moved = false
    local dragStart, startPos
    local iconOriginalPos = iconBtn.Position

    iconBtn.InputBegan:Connect(function(input)
        if isPress(input) then
            pressing = true
            moved = false
            dragStart = input.Position
            startPos = iconBtn.Position
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if pressing and isMove(input) then
            local delta = input.Position - dragStart
            if delta.Magnitude > 8 then moved = true end
            if moved then
                iconBtn.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if pressing and isPress(input) then
            pressing = false
            if not moved then
                iconBtn.Position = iconOriginalPos
                setMinimized(false)
            end
        end
    end))
end

local function cleanup()
    -- ✅ GUARDAR CONFIGURACIÓN AUTOMÁTICAMENTE AL CERRAR
    pcall(saveConfig)

    State.goodOn = false
    State.autoHitOn = false
    State.speedOn = false
    State.jumpOn = false
    State.infJumpOn = false
    State.noclipOn = false
    State.flyOn = false
    State.espOn = false
    State.espPetsOn = false
    State.speedTimerOn = false
    State.fastLoadOn = false
    State.coordsOn = false
    State.spamOn = false
    State.antiAfkOn = false
    State.autoCashOn = false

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
    pcall(FastLoad.stop)
    pcall(Coords.stop)
    pcall(Codes.stopSpam)
    pcall(AntiAFK.stop)
    pcall(AutoCash.stop)

    table.clear(Lang.listeners)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    if gui then gui:Destroy() end

    pcall(function()
        local env = getgenv()
        if env.KalyxHubCleanup == cleanup then env.KalyxHubCleanup = nil end
    end)
end

closeBtn.Activated:Connect(cleanup)
pcall(function() getgenv().KalyxHubCleanup = cleanup end)

-- Guardar al salir del juego
track(LocalPlayer.AncestryChanged:Connect(function(_, parent)
    if not parent then
        pcall(saveConfig)
    end
end))

-- Guardado automático cada 30s como respaldo
task.spawn(function()
    while gui.Parent do
        task.wait(30)
        if not gui.Parent then break end
        pcall(saveConfig)
    end
end)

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
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and isPress(input) then dragging = false end
    end))
end

----------------------------------------------------------------------
-- PANTALLA DE CARGA FUTURISTA (ANIMADA)
----------------------------------------------------------------------

local function playLoadingScreen()
    root.Visible = false

    local overlay = Instance.new("Frame")
    overlay.Name = "Loading"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(3, 3, 10)
    overlay.BackgroundTransparency = 0
    overlay.BorderSizePixel = 0
    overlay.Active = true
    overlay.ZIndex = 100
    overlay.Parent = gui

    local bgGrad = Instance.new("UIGradient")
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 0, 6)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(3, 3, 10)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 0, 8))
    })
    bgGrad.Rotation = 45
    bgGrad.Parent = overlay

    local nebula = Instance.new("ImageLabel")
    nebula.Size = UDim2.fromScale(1.3, 1.3)
    nebula.Position = UDim2.fromScale(-0.15, -0.15)
    nebula.BackgroundTransparency = 1
    nebula.Image = "rbxassetid://5028857084"
    nebula.ImageColor3 = Color3.fromRGB(255, 20, 20)
    nebula.ImageTransparency = 0.6
    nebula.ZIndex = 101
    nebula.Parent = overlay

    for i = 1, 80 do
        local star = Instance.new("Frame")
        local size = math.random(1, 4)
        star.Size = UDim2.fromOffset(size, size)
        star.Position = UDim2.fromScale(math.random(), math.random())
        star.BackgroundColor3 = i % 6 == 0 and Color3.fromRGB(255, 160, 160) or Color3.fromRGB(255, 255, 255)
        star.BackgroundTransparency = math.random(0, 50) / 100
        star.BorderSizePixel = 0
        star.ZIndex = 102
        star.Parent = overlay
        applyCorner(star, size)

        task.spawn(function()
            while overlay.Parent do
                task.wait(math.random(1, 3))
                if not overlay.Parent then break end
                tween(star, 0.6, {BackgroundTransparency = math.random(30, 85) / 100})
                task.wait(0.6)
                if not overlay.Parent then break end
                tween(star, 0.6, {BackgroundTransparency = math.random(0, 50) / 100})
            end
        end)
    end

    -- Línea de escaneo futurista
    local scanLine = Instance.new("Frame")
    scanLine.Size = UDim2.new(1, 0, 0, 2)
    scanLine.Position = UDim2.fromScale(0, 0)
    scanLine.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
    scanLine.BackgroundTransparency = 0.4
    scanLine.BorderSizePixel = 0
    scanLine.ZIndex = 103
    scanLine.Parent = overlay
    task.spawn(function()
        while overlay.Parent do
            scanLine.Position = UDim2.fromScale(0, 0)
            tween(scanLine, 2.5, {Position = UDim2.fromScale(0, 1)})
            task.wait(2.6)
        end
    end)

    -- Rejilla HUD
    local hudGrid = Instance.new("Frame")
    hudGrid.Size = UDim2.fromScale(1, 1)
    hudGrid.BackgroundTransparency = 1
    hudGrid.ZIndex = 103
    hudGrid.Parent = overlay
    for i = 1, 9 do
        local vline = Instance.new("Frame")
        vline.Size = UDim2.new(0, 1, 1, 0)
        vline.Position = UDim2.fromScale(i / 10, 0)
        vline.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
        vline.BackgroundTransparency = 0.9
        vline.BorderSizePixel = 0
        vline.ZIndex = 103
        vline.Parent = hudGrid
    end

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(440, 310)
    card.BackgroundColor3 = Color3.fromRGB(8, 8, 16)
    card.BackgroundTransparency = 0.12
    card.BorderSizePixel = 0
    card.ZIndex = 104
    card.Parent = overlay
    applyCorner(card, 18)
    applyStroke(card, 2, Color3.fromRGB(160, 10, 10), 0.25)

    local cardScale = Instance.new("UIScale")
    cardScale.Scale = math.max(0.5, uiScale.Scale)
    cardScale.Parent = card

    -- Esquinas HUD futuristas
    local function makeCorner(pos, anchor)
        local c = Instance.new("Frame")
        c.AnchorPoint = anchor
        c.Position = pos
        c.Size = UDim2.fromOffset(18, 18)
        c.BackgroundTransparency = 1
        c.ZIndex = 105
        c.Parent = card
        local s = Instance.new("UIStroke")
        s.Thickness = 2
        s.Color = Color3.fromRGB(255, 80, 80)
        s.Transparency = 0.2
        s.Parent = c
        return c
    end
    makeCorner(UDim2.fromOffset(6, 6), Vector2.new(0, 0))
    makeCorner(UDim2.new(1, -6, 0, 6), Vector2.new(1, 0))
    makeCorner(UDim2.new(0, 6, 1, -6), Vector2.new(0, 1))
    makeCorner(UDim2.new(1, -6, 1, -6), Vector2.new(1, 1))

    -- Anillos orbitando alrededor del logo
    for i = 1, 2 do
        local ring = Instance.new("Frame")
        ring.AnchorPoint = Vector2.new(0.5, 0.5)
        ring.Position = UDim2.new(0.5, 0, 0.34, 0)
        ring.Size = UDim2.fromOffset(150 + i * 40, 150 + i * 40)
        ring.BackgroundTransparency = 1
        ring.ZIndex = 105
        ring.Parent = card
        local rs = Instance.new("UIStroke")
        rs.Thickness = 1 + i
        rs.Color = Color3.fromRGB(255, 60, 60)
        rs.Transparency = 0.6
        rs.Parent = ring
        applyCorner(ring, (150 + i * 40) / 2)
        ring.Rotation = i * 45
        task.spawn(function()
            while ring.Parent do
                tween(ring, 2.0, {Rotation = ring.Rotation + 180}, Enum.EasingStyle.Linear)
                task.wait(2.0)
            end
        end)
    end

    -- LOGO VECTORIAL ANIMADO
    local logo = createKalyxLogo(
        card,
        UDim2.fromOffset(150, 150),
        UDim2.new(0.5, -75, 0, 22),
        false
    )
    logo.ZIndex = 106

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.fromOffset(0, 182)
    nameLbl.Size = UDim2.new(1, 0, 0, 32)
    nameLbl.Text = "KALYX HUB"
    styleText(nameLbl, 24, true, TEXT_MAIN, FONT)
    nameLbl.TextStrokeColor3 = RED_BOT
    nameLbl.TextStrokeTransparency = 0.2
    nameLbl.ZIndex = 106
    nameLbl.Parent = card

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.fromOffset(0, 216)
    status.Size = UDim2.new(1, 0, 0, 20)
    status.Text = T("Cargando recursos...")
    styleText(status, 12, true, TEXT_SUB, FONT2)
    status.ZIndex = 106
    status.Parent = card

    local trackBar = Instance.new("Frame")
    trackBar.Position = UDim2.fromOffset(30, 244)
    trackBar.Size = UDim2.new(1, -60, 0, 12)
    trackBar.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
    trackBar.BorderSizePixel = 0
    trackBar.ZIndex = 106
    trackBar.Parent = card
    applyCorner(trackBar, 6)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = WHITE
    fill.BorderSizePixel = 0
    fill.ZIndex = 107
    fill.Parent = trackBar
    applyCorner(fill, 6)
    applyGradient(fill, Color3.fromRGB(255, 130, 130), Color3.fromRGB(140, 10, 10), 0)

    local pct = Instance.new("TextLabel")
    pct.BackgroundTransparency = 1
    pct.Position = UDim2.fromOffset(0, 260)
    pct.Size = UDim2.new(1, 0, 0, 16)
    pct.Text = "0%"
    styleText(pct, 11, false, RED_TOP, FONT)
    pct.ZIndex = 106
    pct.Parent = card

    local ver = Instance.new("TextLabel")
    ver.BackgroundTransparency = 1
    ver.AnchorPoint = Vector2.new(1, 1)
    ver.Position = UDim2.new(1, -14, 1, -10)
    ver.Size = UDim2.fromOffset(70, 14)
    ver.Text = "v" .. VERSION
    ver.TextXAlignment = Enum.TextXAlignment.Right
    styleText(ver, 10, false, TEXT_SUB, FONT2)
    ver.ZIndex = 106
    ver.Parent = card

    task.spawn(function()
        while card.Parent do
            tween(logo, 0.9, {Size = UDim2.fromOffset(160, 160)}, Enum.EasingStyle.Sine)
            tween(logo, 0.9, {Position = UDim2.new(0.5, -80, 0, 17)}, Enum.EasingStyle.Sine)
            task.wait(0.9)
            if not card.Parent then break end
            tween(logo, 0.9, {Size = UDim2.fromOffset(150, 150)}, Enum.EasingStyle.Sine)
            tween(logo, 0.9, {Position = UDim2.new(0.5, -75, 0, 22)}, Enum.EasingStyle.Sine)
            task.wait(0.9)
        end
    end)

    local STEPS = 30
    for i = 1, STEPS do
        if not gui.Parent or not overlay.Parent then break end
        local a = i / STEPS
        tween(fill, 0.05, {Size = UDim2.new(a, 0, 1, 0)})
        pct.Text = math.floor(a * 100) .. "%"
        if a >= 1 then status.Text = T("¡Listo!")
        elseif a >= 0.6 then status.Text = T("Preparando funciones...")
        else status.Text = T("Cargando recursos...") end
        task.wait(0.04)
    end

    task.wait(0.15)
    if overlay and overlay.Parent then overlay:Destroy() end
    root.Visible = true
    local target = math.max(0.42, math.min(1, (gui.AbsoluteSize.X * 0.94) / 560, (gui.AbsoluteSize.Y * 0.9) / 360))
    uiScale.Scale = target * 0.85
    tween(uiScale, 0.25, {Scale = target}, Enum.EasingStyle.Back)
end

task.spawn(function()
    local ok, err = pcall(playLoadingScreen)
    if not ok then
        warn("[KalyxHub] Error en loading: " .. tostring(err))
        local old = gui:FindFirstChild("Loading")
        if old then old:Destroy() end
        root.Visible = true
    end
end)

task.delay(6, function()
    local old = gui and gui:FindFirstChild("Loading")
    if old then old:Destroy() end
    if root then root.Visible = true end
end)

selectTab("PRINCIPAL")
refresh()

print("[KalyxHub] v" .. VERSION .. " cargado")
