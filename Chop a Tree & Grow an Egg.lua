local L = {}
SOURCE = (debug.info and debug.info(1, "s")) or nil
if not SOURCE and typeof(getscriptbytecode) == "function" then
    local sc = pcall(getscriptbytecode) and getscriptbytecode()
    if sc then SOURCE = sc end
end
local function queueAfterTeleport()
    if typeof(queue_on_teleport) == "function" and SOURCE then
        pcall(queue_on_teleport, SOURCE)
    elseif typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and SOURCE then
        pcall(syn.queue_on_teleport, SOURCE)
    elseif typeof(queueonteleport) == "function" and SOURCE then
        pcall(queueonteleport, SOURCE)
    end
end
queueAfterTeleport()

L.Plr = game:GetService("Players")
L.UIS = game:GetService("UserInputService")
L.Run = game:GetService("RunService")
L.Tween = game:GetService("TweenService")
L.TP = game:GetService("TeleportService")
L.Http = game:GetService("HttpService")
L.RepS = game:GetService("ReplicatedStorage")
L.Light = game:GetService("Lighting")
L.CS = game:GetService("CollectionService")
L.WS = game:GetService("Workspace")

L.P = L.Plr.LocalPlayer
if not L.P then
    local t0 = os.clock()
    while not L.Plr.LocalPlayer and (os.clock() - t0) < 5 do task.wait(0.1) end
    L.P = L.Plr.LocalPlayer
end
if not L.P then warn("[PinatHub] LocalPlayer nil") return end

pcall(function()
    if setthreadidentity then setthreadidentity(2) end
    if typeof(getgc) == "function" and typeof(hookfunction) == "function" then
        local gcTable = getgc(true)
        local gcCount = math.min(#gcTable, 1000)
        local x, y
        for i = 1, gcCount do
            if x and y then break end
            local v = gcTable[i]
            if typeof(v) == "table" then
                local a = rawget(v, "Detected")
                local b = rawget(v, "Kill")
                if typeof(a) == "function" and not x then
                    pcall(function() x = a; hookfunction(x, function(...) return true end) end)
                end
                if rawget(v, "Variables") and rawget(v, "Process") and typeof(b) == "function" and not y then
                    pcall(function() y = b; hookfunction(y, function(...) end) end)
                end
            end
        end
    end
end)

if getgenv().__PinatHub_CTEG_Cleanup then
    pcall(getgenv().__PinatHub_CTEG_Cleanup)
end
local cleanupTasks = {}
getgenv().__PinatHub_CTEG_Cleanup = function()
    for _, fn in ipairs(cleanupTasks) do pcall(fn) end
    table.clear(cleanupTasks)
end

local MUGI_I18N = {
    Pengaturan = "Settings", Pencarian = "Search", Salin = "Copy",
    Disalin = "Copied", Batal = "Cancel", Kembali = "Back",
    Tentang = "About", Perbarui = "Update", Telusuri = "Browse",
    Simpan = "Save", Hapus = "Delete", Semua = "All",
    Warna = "Color", Tema = "Theme", Ukuran = "Size",
    Tutup = "Close", Buka = "Open", Pilih = "Select",
    Galeri = "Gallery", Umum = "General", Utama = "Main",
    Lainnya = "Other", Menu = "Menu", Info = "Info",
}
local function translateMugiIndo(src)
    if type(src) ~= "string" then return src end
    for id, en in pairs(MUGI_I18N) do
        src = src:gsub("%f[%a]" .. id .. "%f[%A]", en)
    end
    src = src:gsub("%f[%a]Cari%.%.%.%f[%A]", "Search...")
    src = src:gsub("%f[%a]Cari%f[%A]", "Search")
    src = src:gsub("%f[%a]Ya%f[%A]", "Yes")
    src = src:gsub("%f[%a]Tidak%f[%A]", "No")
    return src
end

local function sanitizeMugi(src)
    if type(src) ~= "string" then return src end
    src = translateMugiIndo(src)
    local p = src:gsub('game:GetService%("CoreGui"%)', '(game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))')
    p = p:gsub('if a2 then a3%%.Parent=a2 end;', 'if a2 then pcall(function() a3.Parent=a2 end) end;')
    return p
end

local MugiHub
do
    if typeof(readfile) == "function" and isfile and isfile("MugiUI.lua") then
        pcall(function()
            local fn = loadstring(sanitizeMugi(readfile("MugiUI.lua"))) or loadstring(readfile("MugiUI.lua"))
            local res = fn()
            if res and res.Library then MugiHub = res end
        end)
    end
    if not MugiHub then
        for _, url in ipairs({"https://raw.githubusercontent.com/ftgless/MugiGen2/main/UI","https://raw.githubusercontent.com/ftgless/Mugi/refs/heads/main/UI"}) do
            local ok, res = pcall(function() return game:HttpGet(url, true) end)
            if ok and type(res) == "string" and #res > 1000 then
                local fn = loadstring(sanitizeMugi(res)) or loadstring(res)
                if fn then
                    local runOk, ret = pcall(fn)
                    if runOk and ret and ret.Library then MugiHub = ret; break end
                end
            end
        end
    end
    if not MugiHub or not MugiHub.Library then
        warn("[PinatHub] Failed to load Mugi Gen 2 Library")
        return
    end
end

HostUI = MugiHub.Library

local isMobile = L.UIS.TouchEnabled and not L.UIS.KeyboardEnabled
vpSize = (L.WS.CurrentCamera and L.WS.CurrentCamera.ViewportSize) or Vector2.new(1920, 1080)
local targetWidth = isMobile and math.clamp(math.floor(vpSize.X * 0.90), 480, 560) or 600
local targetHeight = isMobile and math.clamp(math.floor(vpSize.Y * 0.85), 320, 380) or 400

local NEON = {
    bg = Color3.fromRGB(26, 26, 30),
    panel = Color3.fromRGB(36, 36, 42),
    accent = Color3.fromRGB(178, 186, 199),
    stroke = Color3.fromRGB(205, 212, 222),
    text = Color3.fromRGB(228, 230, 236),
}
UI_scaleObj = nil

local PINAT_LOGO_ID = "rbxassetid://118264723961739"

local function CreatePinatLogo(parent, size, isWatermark)
    local numSize = type(size) == "number" and size or 24
    local container = Instance.new("Frame")
    container.Name = isWatermark and "Pinat_Watermark" or "Pinat_Logo"
    container.Size = typeof(size) == "UDim2" and size or UDim2.new(0, numSize, 0, numSize)
    container.BackgroundTransparency = isWatermark and 1 or 0.15
    container.BackgroundColor3 = NEON.bg
    container.BorderSizePixel = 0
    container.Active = false
    container.AnchorPoint = isWatermark and Vector2.new(0.5, 0.5) or Vector2.new(0, 0)
    if isWatermark then
        container.Position = UDim2.new(0.68, 0, 0.52, 0)
        container.ZIndex = 0
    end
    local cCorner = Instance.new("UICorner")
    cCorner.CornerRadius = UDim.new(0, math.clamp(math.floor(numSize * 0.28), 4, 36))
    cCorner.Parent = container
    if not isWatermark then
        local cStroke = Instance.new("UIStroke")
        cStroke.Thickness = 1.2
        cStroke.Color = NEON.stroke
        cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        cStroke.Parent = container
    end
    local cImage = Instance.new("ImageLabel")
    cImage.Name = "LogoImage"
    cImage.Size = UDim2.new(1, 0, 1, 0)
    cImage.BackgroundTransparency = 1
    cImage.Image = PINAT_LOGO_ID
    cImage.ScaleType = Enum.ScaleType.Fit
    cImage.ImageTransparency = isWatermark and 0.85 or 0
    cImage.Parent = container
    if parent then container.Parent = parent end
    return container
end

local function neonizeGui(mugiGui)
    if not mugiGui then return end
    local dropShadow = mugiGui:FindFirstChild("DropShadowHolder")
    local main = dropShadow and dropShadow:FindFirstChild("Main")
    if main then
        main.BackgroundColor3 = NEON.bg
        main.BackgroundTransparency = 0.08
        if not main:FindFirstChild("Pinat_Watermark") then
            CreatePinatLogo(main, 220, true)
        end
        local top = main:FindFirstChild("Top")
        if top then
            top.BackgroundColor3 = NEON.panel
            local titleHolder = top:FindFirstChild("TitleHolder")
            if titleHolder and not titleHolder:FindFirstChild("Pinat_Logo") then
                local iconSlot = titleHolder:FindFirstChild("IconSlot")
                if iconSlot then
                    iconSlot.Visible = true
                    CreatePinatLogo(iconSlot, 20, false)
                else
                    local hLogo = CreatePinatLogo(titleHolder, 20, false)
                    hLogo.LayoutOrder = -1
                end
            end
        end
        for _, d in ipairs(main:GetDescendants()) do
            if d:IsA("Frame") or d:IsA("TextButton") or d:IsA("TextLabel") or d:IsA("ScrollingFrame") or d:IsA("ImageButton") then
                local c = d.BackgroundColor3
                if c.R + c.G + c.B > 0 and d.BackgroundTransparency < 0.99 then
                    local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
                    local sat = mx - mn
                    local lum = (c.R + c.G + c.B) / 3
                    if sat > 0.06 and lum < 0.25 then
                        d.BackgroundColor3 = NEON.panel
                    elseif sat > 0.10 then
                        d.BackgroundColor3 = NEON.accent
                    elseif lum >= 0.25 and lum < 0.45 then
                        d.BackgroundColor3 = NEON.panel
                    end
                end
            elseif d:IsA("UIStroke") then
                d.Color = NEON.stroke
                if d.Transparency > 0.85 then d.Transparency = 0.35 end
            end
            if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Text and #d.Text > 0 then
                local t = translateMugiIndo(d.Text)
                if t ~= d.Text then d.Text = t end
            end
        end
    end
    local openClose = mugiGui:FindFirstChild("OpenClose")
    if openClose then
        if openClose:IsA("ImageButton") or openClose:IsA("ImageLabel") then
            openClose.Image = PINAT_LOGO_ID
        end
        local bubbleContent = openClose:FindFirstChild("BubbleContent")
        if bubbleContent then
            if bubbleContent:IsA("ImageButton") or bubbleContent:IsA("ImageLabel") then
                bubbleContent.Image = PINAT_LOGO_ID
            end
            if not bubbleContent:FindFirstChild("Pinat_Logo") then
                local bLogo = CreatePinatLogo(bubbleContent, 24, false)
                bLogo.Position = UDim2.new(0.5, 0, 0.5, 0)
                bLogo.AnchorPoint = Vector2.new(0.5, 0.5)
            end
        end
    end
end

local function injectPinatStyling()
    task.defer(function()
        task.wait(0.4)
        local parentGui = (type(gethui) == "function" and gethui())
            or (L.P and L.P:FindFirstChildOfClass("PlayerGui"))
        local mugiGui = parentGui and (parentGui:FindFirstChild("MugiHub") or parentGui:FindFirstChild("MugiHubNotify"))
        if not mugiGui then
            pcall(function()
                mugiGui = parentGui and parentGui:FindFirstChild("MugiHub")
            end)
        end
        if not mugiGui then return end
        local main = mugiGui:FindFirstChild("DropShadowHolder") and mugiGui.DropShadowHolder:FindFirstChild("Main")
        if main then
            main.Size = UDim2.fromOffset(targetWidth, targetHeight)
            if not main:FindFirstChild("PinatUIScale") then
                local sc = Instance.new("UIScale")
                sc.Name = "PinatUIScale"
                local pref = (type(Config) == "table" and tonumber(Config.UIScaleValue)) or 0
                sc.Scale = (pref > 0) and pref or (isMobile and 1.08 or 1.18)
                sc.Parent = main
                UI_scaleObj = sc
            end
        end
        neonizeGui(mugiGui)
    end)
end

local RS = L.RepS
local EggGame = RS:WaitForChild("EggGame")
Remotes = EggGame:WaitForChild("Remotes")

local R = {}
do
    local names = {"TreeChop","TreeHit","TreeFell","GiantTree","HatchEgg","BatSwing","BatHit",
        "EggFed","EggXPGain","ClaimQuest","AfkHop","AdminLive","Notify","Knockback","MoonEgg","HatchReveal"}
    for _, n in ipairs(names) do
        R[n] = Remotes:FindFirstChild(n)
    end
    local fnames = {"AxeShop","MountShop","ChristmasSpin","ChristmasShop","Garden"}
    for _, n in ipairs(fnames) do
        R[n] = Remotes:FindFirstChild(n)
    end
end

local ZonesMod
pcall(function() ZonesMod = require(EggGame:WaitForChild("Zones")) end)

local AXES = {
    {Name = "Starting Axe", Bonus = 1.0, Price = 0},
    {Name = "Lumberjack Axe", Bonus = 1.2, Price = 15},
    {Name = "Bronze Axe", Bonus = 1.3, Price = 25},
    {Name = "Jungle Axe", Bonus = 1.4, Price = 40},
    {Name = "Frost Axe", Bonus = 1.5, Price = 80},
    {Name = "Magma Axe", Bonus = 1.6, Price = 160},
    {Name = "Crystal Axe", Bonus = 1.75, Price = 300},
    {Name = "Shadow Axe", Bonus = 1.9, Price = 600},
    {Name = "Storm Axe", Bonus = 2.1, Price = 1200},
    {Name = "Celestial Axe", Bonus = 2.4, Price = 2600},
    {Name = "Spirit Axe", Bonus = 2.75, Price = 5060},
}

CHOP_HIT_COOLDOWN = 0.38
CHOP_REACH = 12
GIANT_TREE_CENTER = Vector3.new(-47.32, 0, 0)
GIANT_TREE_REACH = 40
GIANT_CHOP_TICK = 0.28
PICKUP_HOLD = 0.5
CONVEYOR_BUY_HOLD = 0.6
BAT_RANGE = 7
BAT_COOLDOWN = 1.0

Config = {
    AutoChop = false,
    AutoPick = false,
    AutoFeed = false,
    DeliverConveyor = true,
    AutoHatch = false,
    FlyCarry = true,
    FlyToTree = false,
    ChopGiantTree = false,
    AutoBat = false,
    AutoAxe = false,
    AutoQuest = false,
    AutoSpin = false,
    AutoDrops = false,
    AutoBuyFruit = false,
    TurboMode = false,
    SmartFeed = false,
    SmartFarm = true,
    MultiBat = true,
    TitanFight = false,
    AutoTrain = false,
    AutoTrainUpg = false,
    AutoSwingNative = false,
    AutoGarden = false,
    AutoXmasShop = false,
    AutoMount = false,
    AutoMoonEgg = false,
    StatsOverlay = false,
    UIScaleValue = 0,
    TpwalkEnabled = false,
    TpwalkSpeed = 1.5,
    NoclipEnabled = false,
    InfJump = false,
    WalkSpeedEnabled= false,
    WalkSpeedValue = 16,
    JumpPowerEnabled= false,
    JumpPowerValue = 50,
    Fullbright = false,
    ReduceLag = false,
    AutoWebhook = false,
    WebhookURL = "",
}

vStatus = { Text = "Idle" }
local FRUIT_XP = {}
startTime = os.time()
startCash = nil
lastFPS = 60
fpsConn = L.Run.Heartbeat:Connect(function(dt)
    if dt > 0 then lastFPS = math.floor(1/dt) end
end)
table.insert(cleanupTasks, function() if fpsConn then fpsConn:Disconnect() end end)

DEBUG = true
local function dbg(...) if DEBUG then print("[PinatHub]", ...) end end
local function fmtInt(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    out = out:gsub("^,", "")
    return out
end
local function fmtTime(t)
    local h = math.floor(t / 3600)
    local m = math.floor((t % 3600) / 60)
    local s = t % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end
local function getPing()
    local ok, ping = pcall(function() return L.P:GetNetworkPing() end)
    return ok and math.floor(ping * 1000) or 0
end
local function notify(title, content, dur)
    pcall(function()
        HostUI:Notify({ Title = title or "PinatHub", Content = content or "", Duration = dur or 3 })
    end)
end

local function getCash()
    local w = L.P:FindFirstChild("Wallet")
    local c = w and w:FindFirstChild("Cash")
    if c and c:IsA("NumberValue") then return c.Value end
    return 0
end
local function getAttr(name)
    local v = L.P:GetAttribute(name)
    return (typeof(v) == "number") and v or 0
end

local function getChar()
    local c = L.P.Character
    if not c then return nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function safeFire(remote, ...)
    if not remote then return false end
    local ok, err = pcall(function(...) remote:FireServer(...) end, ...)
    if not ok then dbg("FireServer failed:", err) end
    return ok
end
local function safeInvoke(remote, ...)
    if not remote then return nil end
    local ok, res = pcall(function(...) return remote:InvokeServer(...) end, ...)
    if not ok then dbg("InvokeServer failed:", res) end
    return ok and res or nil
end

local function getOwnPlot()
    if ZonesMod then
        local ok, plot = pcall(ZonesMod.plotOf, L.P)
        if ok and plot then return plot end
    end
    local plots = L.WS:FindFirstChild("Plots")
    if plots then
        for _, pl in ipairs(plots:GetChildren()) do
            if pl:GetAttribute("OwnerUserId") == L.P.UserId then return pl end
        end
    end
    return nil
end

local function modelPos(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local ok, pv = pcall(function() return obj:GetPivot().Position end)
        if ok then return pv end
    end
    return nil
end

local function getEggPrompts()
    local out = {}
    local plot = getOwnPlot()
    if not plot then return out end
    for _, pr in ipairs(plot:GetDescendants()) do
        if pr:IsA("ProximityPrompt") and pr.Name == "EggPrompt" then
            table.insert(out, pr)
        end
    end
    return out
end

local function getFeedTargetPos()
    local best, bestD = nil, math.huge
    for _, pr in ipairs(getEggPrompts()) do
        local p = modelPos(pr.Parent)
        local chr, _, hrp = getChar()
        if p and hrp then
            local d = (p - hrp.Position).Magnitude
            if d < bestD then best, bestD = p, d end
        elseif p and not best then
            best = p
        end
    end
    return best
end

DELIVERY_COORD = Vector3.new(87.152, 3.370, -14.762)

local function getConveyorTargetPos()
    local ok, pos = pcall(function()
        local lobby = L.WS:FindFirstChild("Lobby")
        local conv = lobby and lobby:FindFirstChild("FruitConveyor")
        if not conv then return nil end
        local belt = conv:FindFirstChild("Belt") or conv:FindFirstChild("BeltWest")
        if belt and belt:IsA("BasePart") then
            local b = belt.Position
            return Vector3.new(b.X, 3.37, b.Z + (belt.Size.Z / 2) + 2)
        end
        local fruits = conv:FindFirstChild("Fruits")
        local f = fruits and fruits:FindFirstChildWhichIsA("Model")
        if f then
            local okCF, pv = pcall(function() return f:GetPivot().Position end)
            if okCF and pv then return Vector3.new(pv.X, 3.37, pv.Z) end
        end
        return nil
    end)
    if ok and pos then return pos end
    return DELIVERY_COORD
end

local function getDeliverTargetPos()
    if Config.DeliverConveyor then
        return getConveyorTargetPos()
    end
    return getFeedTargetPos()
end

local function drivePrompt(prompt, extraHold)
    if not prompt or not prompt.Enabled then return false end
    local _, _, hrp = getChar()
    if not hrp then return false end
    local pos = modelPos(prompt.Parent) or (prompt.Parent and prompt.Parent.Parent and modelPos(prompt.Parent.Parent))
    if not pos then return false end
    local dist = (pos - hrp.Position).Magnitude
    local maxDist = prompt.MaxActivationDistance or 10
    if dist > maxDist then
        dbg("prompt too far", dist, maxDist)
        return false
    end
    local ok, err = pcall(function()
        prompt:InputHoldBegin()
        task.wait((prompt.HoldDuration or 0) + (extraHold or 0.35))
        prompt:InputHoldEnd()
    end)
    if not ok then dbg("drivePrompt error:", err) end
    return ok
end

TWEEN_SPEED, MIN_DURATION, RISE_OFFSET = 120, 0.1, 20

local function zeroVel(part)
    if not part then return end
    pcall(function()
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function tweenCF(hrp, goalCF, duration)
    local tween = L.Tween:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = goalCF })
    local done = false
    local conn = tween.Completed:Connect(function(s)
        if s == Enum.PlaybackState.Completed then done = true end
    end)
    tween:Play()
    while not done do
        if not hrp.Parent then
            tween:Cancel()
            if conn then conn:Disconnect() end
            return false
        end
        task.wait(0.03)
    end
    if conn then conn:Disconnect() end
    return true
end

local function pinAfterLand(hrp, goalCF, seconds)
    local t0 = os.clock()
    while hrp.Parent and os.clock() - t0 < (seconds or 0.25) do
        if (hrp.Position - goalCF.Position).Magnitude > 1.5 then
            hrp.CFrame = goalCF
            zeroVel(hrp)
        end
        L.Run.Heartbeat:Wait()
    end
end

local function teleportTo(target, travelY)
    local char = L.P.Character
    if not char then return false, "no character" end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false, "no HRP" end
    travelY = travelY or (target.Y + 25)
    local startCF = hrp.CFrame
    local startPos = startCF.Position
    local rot = startCF - startPos
    zeroVel(hrp)
    hrp.Anchored = true
    local upPos = Vector3.new(startPos.X, travelY, startPos.Z)
    local upDist = (upPos - startPos).Magnitude
    if upDist > 0.5 then
        if not tweenCF(hrp, CFrame.new(upPos) * rot, math.max(MIN_DURATION, upDist / TWEEN_SPEED)) then
            hrp.Anchored = false
            zeroVel(hrp)
            return false, "lost char (1)"
        end
    end
    local flatTarget = Vector3.new(target.X, travelY, target.Z)
    local flatVec = flatTarget - upPos
    local flatDist = flatVec.Magnitude
    local nearPos
    if flatDist <= RISE_OFFSET + 1 then
        nearPos = upPos
    else
        nearPos = flatTarget - flatVec.Unit * RISE_OFFSET
    end
    local slideDist = (nearPos - upPos).Magnitude
    if slideDist > 0.5 then
        if not tweenCF(hrp, CFrame.new(nearPos) * rot, math.max(MIN_DURATION, slideDist / TWEEN_SPEED)) then
            hrp.Anchored = false
            zeroVel(hrp)
            return false, "lost char (2)"
        end
    end
    local dropPos = Vector3.new(nearPos.X, target.Y + 3, nearPos.Z)
    local dropDist = (dropPos - nearPos).Magnitude
    if dropDist > 0.5 then
        if not tweenCF(hrp, CFrame.new(dropPos) * rot, math.max(MIN_DURATION, dropDist / TWEEN_SPEED)) then
            hrp.Anchored = false
            zeroVel(hrp)
            return false, "lost char (3)"
        end
    end
    local goalCF = CFrame.new(target) * rot
    if not hrp.Parent then return false, "lost char (4)" end
    local finalDist = (hrp.Position - goalCF.Position).Magnitude
    if finalDist > 0.15 then
        tweenCF(hrp, goalCF, math.max(0.08, finalDist / TWEEN_SPEED))
    end
    if hrp.Parent then
        hrp.CFrame = goalCF
        zeroVel(hrp)
        hrp.Anchored = false
        zeroVel(hrp)
        pinAfterLand(hrp, goalCF, 0.25)
    end
    return true
end

local function safeTeleport(target, travelY)
    local ok, err = pcall(teleportTo, target, travelY)
    if not ok then
        dbg("teleport error:", err)
        local c = L.P.Character
        local h = c and c:FindFirstChild("HumanoidRootPart")
        if h then
            pcall(function() h.Anchored = false end)
            zeroVel(h)
        end
        return false, err
    end
    return ok
end

local function equippedTool()
    local char = L.P.Character
    if not char then return nil end
    local t = char:FindFirstChildOfClass("Tool")
    return t
end

local function equipTaggedTool(tag)
    local char = L.P.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and L.CS:HasTag(t, tag) then return t end
    end
    local bp = L.P:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and L.CS:HasTag(t, tag) then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    pcall(function() hum:EquipTool(t) end)
                    task.wait(0.25)
                    if t.Parent == char then return t end
                end
            end
        end
    end
    return nil
end

local function equipAnyTool()
    if equippedTool() then return equippedTool() end
    local t = equipTaggedTool("EggGameAxe")
    if t then return t end
    local char = L.P.Character
    local bp = L.P:FindFirstChildOfClass("Backpack")
    if char and bp then
        local hum = char:FindFirstChildOfClass("Humanoid")
        local tool = bp:FindFirstChildWhichIsA("Tool")
        if hum and tool then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.2)
            return tool
        end
    end
    return nil
end

HOVER_HEIGHT = 25
HOVER_DEADBAND = 1.0
CARRY_WALKSPEED = 150
HOVER_STOP_DIST = 10
CARRY_STOP_DIST = 6
CARRY_TIMEOUT = 40

carryingNow = false

local function startCarryHover(reason)
    if carryingNow then return end
    local char, hum, hrp = getChar()
    if not hum or not hrp then return end
    local dest = getDeliverTargetPos()
    if not dest then
        dbg("no delivery target found — hover aborted")
        return
    end
    local TARGET = Vector3.new(dest.X, dest.Y, dest.Z)
    local conveyorMode = Config.DeliverConveyor
    carryingNow = true
    dbg("HOVER start (" .. tostring(reason) .. ") -> " .. tostring(TARGET)
        .. (conveyorMode and " [conveyor]" or " [egg]"))
    local originalSpeed = hum.WalkSpeed
    local originalJP = hum.JumpPower
    local originalUseJP = hum.UseJumpPower
    hum.UseJumpPower = true
    hum.WalkSpeed = CARRY_WALKSPEED
    task.spawn(function()
        local okH, errH = pcall(function()
            local startTimeC = os.clock()
            local lastMoveTo = 0
            while char.Parent and hum.Parent do
                task.wait(0.03)
                if not L.P:GetAttribute("CarriedFruit") then
                    dbg("fruit lost/delivered — hover end")
                    break
                end
                local y = hrp.Position.Y
                local distToTarget = (hrp.Position - TARGET).Magnitude
                if distToTarget <= HOVER_STOP_DIST then break end
                if y < HOVER_HEIGHT - HOVER_DEADBAND then
                    local gap = HOVER_HEIGHT - y
                    local neededV = math.sqrt(2 * 196.2 * gap)
                    hum.JumpPower = math.clamp(neededV, 30, 300)
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
                if os.clock() - lastMoveTo > 0.1 then
                    lastMoveTo = os.clock()
                    hum:MoveTo(TARGET)
                end
                if os.clock() - startTimeC > CARRY_TIMEOUT then
                    dbg("HOVER timeout")
                    break
                end
            end
            while char.Parent and hum.Parent do
                task.wait(0.1)
                local dist = (hrp.Position - TARGET).Magnitude
                if dist <= CARRY_STOP_DIST then break end
                hum:MoveTo(TARGET)
                if os.clock() - startTimeC > CARRY_TIMEOUT + 10 then break end
            end
        end)
        if not okH then dbg("HOVER error:", errH) end
        pcall(function()
            if hum.Parent then
                hum.WalkSpeed = originalSpeed
                hum.JumpPower = originalJP
                hum.UseJumpPower = originalUseJP
            end
        end)
        pcall(function()
            if conveyorMode and char.Parent and hum.Parent and L.P:GetAttribute("CarriedFruit") then
                local _, _, hrp2 = getChar()
                if hrp2 and (hrp2.Position - TARGET).Magnitude <= 14 then
                    for attempt = 1, 4 do
                        if not L.P:GetAttribute("CarriedFruit") then break end
                        local done = false
                        local near = nil
                        local bestD = math.huge
                        local scanRoot = L.WS:FindFirstChild("Lobby") or L.WS
                        for _, d in ipairs(scanRoot:GetDescendants()) do
                            if d:IsA("ProximityPrompt") and d.Enabled and d.Parent then
                                local p = modelPos(d.Parent)
                                if p and (p - hrp2.Position).Magnitude < bestD then
                                    bestD = (p - hrp2.Position).Magnitude
                                    near = d
                                end
                            end
                        end
                        if near and bestD <= (near.MaxActivationDistance or 10) + 2 then
                            done = drivePrompt(near, 0.7)
                            if done then task.wait(0.5) end
                        else
                            break
                        end
                    end
                end
            end
        end)
        carryingNow = false
        dbg("hover finished")
    end)
end

L.P:GetAttributeChangedSignal("CarriedFruit"):Connect(function()
    local carried = L.P:GetAttribute("CarriedFruit")
    if carried then
        dbg("CARRY START:", tostring(carried))
        vStatus.Text = "Carrying: " .. tostring(carried)
        if Config.FlyCarry then
            startCarryHover("pickup")
        end
    else
        vStatus.Text = Config.AutoChop and "Chopping..." or "Idle"
    end
end)

local function attachCharFruitWatch(char)
    char.ChildAdded:Connect(function(inst)
        if inst.Name == "CarriedFruit" and Config.FlyCarry then
            startCarryHover("weld")
        end
    end)
end
L.P.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    attachCharFruitWatch(char)
end)
if L.P.Character then attachCharFruitWatch(L.P.Character) end

lastChop = 0
farmZones = {}
selectedZone = nil

local treeTooStrong, bestZoneForForce, curtainClosed, zoneRecommended

local function rescanZones()
    farmZones = {}
    local lobby = L.WS:FindFirstChild("Lobby")
    local tz = lobby and lobby:FindFirstChild("TreeZones")
    if tz then
        for _, z in ipairs(tz:GetChildren()) do
            local ground = z:FindFirstChild("Ground") or z:FindFirstChildWhichIsA("BasePart")
            if ground then
                table.insert(farmZones, { Name = z.Name, Num = tonumber(z:GetAttribute("Zone")), Pos = ground.Position, Model = z })
            end
        end
        table.sort(farmZones, function(a, b) return a.Name < b.Name end)
    end
    return farmZones
end

local function getStandingTrees()
    local out = {}
    local force = Config.SmartFarm and getAttr("Force") or math.huge
    for _, t in ipairs(L.CS:GetTagged("FruitTree")) do
        if t:IsA("Model") and t:GetAttribute("State") == "Standing" then
            if not treeTooStrong(t, force) then
                local pos = modelPos(t)
                if pos then table.insert(out, { Model = t, Pos = pos }) end
            end
        end
    end
    return out
end

local function nearestStandingTree(fromPos, maxDist, zoneName)
    local best, bestD = nil, maxDist or math.huge
    for _, e in ipairs(getStandingTrees()) do
        local inZone = (not zoneName) or (e.Model:GetAttribute("Zone") == zoneName) or (e.Model.Name:find(zoneName, 1, true) ~= nil)
        if inZone then
            local d = (e.Pos - fromPos).Magnitude
            if d < bestD then best, bestD = e, d end
        end
    end
    return best, bestD
end

local function isHoldingFruit()
    return L.P:GetAttribute("CarriedFruit") ~= nil
end

flyBusy = false
cachedAxe = nil
stickyTree = nil

local function getAxeFast(char)
    if cachedAxe and cachedAxe.Parent == char and L.CS:HasTag(cachedAxe, "EggGameAxe") then
        return cachedAxe
    end
    cachedAxe = equipTaggedTool("EggGameAxe")
    return cachedAxe
end

local function smartFarmGuard(zoneName)
    if not Config.SmartFarm then return zoneName end
    if curtainClosed() then
        vStatus.Text = "Curtain closing — waiting for reset..."
        return "CURTAIN"
    end
    local force = getAttr("Force")
    local bz = bestZoneForForce(force)
    if zoneName then
        local selNum
        for _, z in ipairs(farmZones) do
            if z.Name == zoneName then selNum = z.Num break end
        end
        if selNum and selNum > bz then
            local target
            for _, z in ipairs(farmZones) do
                if z.Num == bz then target = z.Name break end
            end
            if target and target ~= zoneName then
                selectedZone = target
                vStatus.Text = ("Zone needs 💪%s. Too strong. Switched to %s (💪%s)")
                    :format(fmtInt(zoneRecommended(selNum)), target, fmtInt(force))
                notify("Smart Farm", "Zone needs 💪" .. fmtInt(zoneRecommended(selNum)) .. ". Switched to " .. target, 4)
            else
                selectedZone = nil
            end
            return selectedZone
        end
        return zoneName
    end
    for _, z in ipairs(farmZones) do
        if z.Num == bz then
            selectedZone = z.Name
            return z.Name
        end
    end
    return nil
end

local function chopStep()
    local char, hum, hrp = getChar()
    if not hrp or isHoldingFruit() then return end
    if L.P:GetAttribute("TreeFilm") then return end
    local now = os.clock()
    local hitCooldown = Config.TurboMode and 0.36 or CHOP_HIT_COOLDOWN
    if now - lastChop < hitCooldown then return end
    local axe = getAxeFast(char)
    if not axe then
        cachedAxe = nil
        vStatus.Text = "No Axe in Backpack!"
        return
    end
    local zoneName = smartFarmGuard(selectedZone)
    if zoneName == "CURTAIN" then return end
    local entry = nil
    if stickyTree and stickyTree.Model.Parent and stickyTree.Model:GetAttribute("State") == "Standing" then
        if not treeTooStrong(stickyTree.Model, getAttr("Force")) and (stickyTree.Pos - hrp.Position).Magnitude <= CHOP_REACH + 2 then
            entry = stickyTree
        else
            stickyTree = nil
        end
    end
    if not entry then
        entry = nearestStandingTree(hrp.Position, CHOP_REACH, zoneName)
        if entry then stickyTree = entry end
    end
    if entry then
        lastChop = now
        local znum = tonumber(entry.Model:GetAttribute("Zone"))
        local rec = znum and zoneRecommended(znum)
        vStatus.Text = ("Chopping: %s%s (💪%s / needs 💪%s)"):format(
            tostring(entry.Model.Name),
            znum and (" [Z" .. znum .. "]") or "",
            fmtInt(getAttr("Force")),
            rec and fmtInt(rec) or "?")
        safeFire(R.TreeChop, entry.Model)
        return
    end
    stickyTree = nil
    if Config.FlyToTree and not flyBusy then
        entry = nearestStandingTree(hrp.Position, math.huge, zoneName)
        if entry then
            vStatus.Text = "Flying to tree..."
            flyBusy = true
            local treeModel = entry.Model
            local target = Vector3.new(entry.Pos.X, entry.Pos.Y + 4, entry.Pos.Z)
            task.spawn(function()
                safeTeleport(target, entry.Pos.Y + 30)
                task.wait(0.4)
                if not treeModel.Parent or treeModel:GetAttribute("State") ~= "Standing" then
                    stickyTree = nil
                end
                flyBusy = false
            end)
            lastChop = now + 0.5
        end
    end
end

local function giantTreeOpen()
    local folder = RS:FindFirstChild("GiantTree")
    if not folder then return false end
    local startAt = folder:GetAttribute("StartAt")
    if not startAt then return false end
    for _, a in ipairs({"FallAt", "PausedAt", "AbortAt"}) do
        if folder:GetAttribute(a) then return false end
    end
    local ok, now = pcall(function() return workspace:GetServerTimeNow() end)
    if ok and type(startAt) == "number" and now < startAt then return false end
    return true
end

lastGiantChop = 0
local function giantChopStep()
    if not Config.ChopGiantTree then return end
    local _, _, hrp = getChar()
    if not hrp or isHoldingFruit() then return end
    if (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(GIANT_TREE_CENTER.X, 0, GIANT_TREE_CENTER.Z)).Magnitude > GIANT_TREE_REACH then return end
    if not giantTreeOpen() then return end
    local now = os.clock()
    if now - lastGiantChop < GIANT_CHOP_TICK then return end
    lastGiantChop = now
    safeFire(R.GiantTree, "Chop")
end

local function getGroundFruitPrompts()
    local out = {}
    local gf = L.WS:FindFirstChild("GroundFruits")
    if not gf then return out end
    local uid = L.P.UserId
    for _, f in ipairs(gf:GetChildren()) do
        local onlyFor = f:GetAttribute("OnlyFor")
        if onlyFor == nil or onlyFor == uid then
            local pr = f:FindFirstChildWhichIsA("ProximityPrompt", true)
            local gone = f:GetAttribute("Gone") or f:GetAttribute("Despawning")
            if pr and pr.Enabled and not gone and f.Parent then
                local pos = modelPos(f)
                if pos then table.insert(out, { Prompt = pr, Pos = pos, Model = f }) end
            end
        end
    end
    return out
end

pickBusy = false
local function pickStep()
    if pickBusy or isHoldingFruit() then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    local fruits = getGroundFruitPrompts()
    if #fruits == 0 then return end
    local best = nil
    if Config.SmartFeed then
        local bestScore = -1
        for _, e in ipairs(fruits) do
            local d = (e.Pos - hrp.Position).Magnitude
            if d <= 18 then
                local fname = e.Model:GetAttribute("Fruit") or e.Model.Name
                local score = (FRUIT_XP[fname] or 0) - d * 0.01
                if score > bestScore then best, bestScore = e, score end
            end
        end
    end
    if not best then
        local bestD = math.huge
        for _, e in ipairs(fruits) do
            local d = (e.Pos - hrp.Position).Magnitude
            if d < bestD then best, bestD = e, d end
        end
    end
    if not best then return end
    local bestD = (best.Pos - hrp.Position).Magnitude
    if bestD > 18 then
        if Config.FlyToTree then
            pickBusy = true
            vStatus.Text = "Flying to fruit..."
            task.spawn(function()
                safeTeleport(Vector3.new(best.Pos.X, best.Pos.Y + 3, best.Pos.Z), best.Pos.Y + 25)
                task.wait(0.3)
                pickBusy = false
            end)
        end
        return
    end
    pickBusy = true
    vStatus.Text = "Picking fruit..."
    task.spawn(function()
        if best.Prompt.Enabled and best.Model.Parent then
            drivePrompt(best.Prompt, PICKUP_HOLD + 0.3)
        end
        task.wait(0.4)
        pickBusy = false
    end)
end

feedBusy = false
local function feedStep()
    if feedBusy or not isHoldingFruit() then return end
    if Config.DeliverConveyor then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    local prompts = getEggPrompts()
    if #prompts == 0 then
        vStatus.Text = "No EggPrompt on your plot!"
        return
    end
    feedBusy = true
    task.spawn(function()
        for _, pr in ipairs(prompts) do
            if not isHoldingFruit() then break end
            drivePrompt(pr, 0.4)
            task.wait(0.5)
        end
        feedBusy = false
    end)
end

lastHatch = 0
local function hatchStep()
    local now = os.clock()
    if now - lastHatch < 5 then return end
    lastHatch = now
    local plots = L.WS:FindFirstChild("Plots")
    if not plots then return end
    local uid = L.P.UserId
    local ready = {}
    for _, plot in ipairs(plots:GetChildren()) do
        local eggs = plot:FindFirstChild("Eggs")
        if eggs then
            for _, egg in ipairs(eggs:GetChildren()) do
                if egg:GetAttribute("OwnerUserId") == uid and egg:GetAttribute("Ready") == true then
                    local id = egg:GetAttribute("EggId")
                    if type(id) == "string" and #id > 0 then
                        table.insert(ready, id)
                    end
                end
            end
        end
    end
    for _, id in ipairs(ready) do
        equipAnyTool()
        task.wait(0.2)
        vStatus.Text = "Hatching egg..."
        safeFire(R.HatchEgg, id)
        task.wait(1)
        break
    end
end

claimedQuests = {}
lastQuestScan = 0
local function questStep()
    local now = os.clock()
    if now - lastQuestScan < 15 then return end
    lastQuestScan = now
    local raw = L.P:GetAttribute("Quests")
    if type(raw) ~= "string" then return end
    local ok, list = pcall(function() return L.Http:JSONDecode(raw) end)
    if not ok or type(list) ~= "table" then return end
    for _, q in ipairs(list) do
        if type(q) == "table" and q.done == true and q.id and not claimedQuests[q.id] then
            safeFire(R.ClaimQuest, q.id)
            claimedQuests[q.id] = true
            dbg("claimed quest:", q.id)
            task.wait(0.5)
        end
    end
end

lastSpin = 0
local function spinStep()
    local now = os.clock()
    if now - lastSpin < 12 then return end
    lastSpin = now
    local spins = getAttr("ChristmasSpins")
    if spins > 0 then
        local res = safeInvoke(R.ChristmasSpin, "spin")
        if res ~= nil then dbg("spin result:", tostring(res)) end
    end
end

liveDrops = {}
do
    local AdminLiveShared
    pcall(function()
        AdminLiveShared = require(RS:WaitForChild("Shared"):WaitForChild("AdminLive"))
    end)
    local folderName = (AdminLiveShared and AdminLiveShared.FolderName) or "AdminLive"
    local folder = RS:FindFirstChild(folderName)
    if folder then
        folder.ChildAdded:Connect(function(child)
            liveDrops[child] = child.Name
            child.AncestryChanged:Connect(function(_, parent)
                if not parent then liveDrops[child] = nil end
            end)
        end)
        for _, c in ipairs(folder:GetChildren()) do liveDrops[c] = c.Name end
    end
    task.spawn(function()
        task.wait(3)
        safeFire(R.AdminLive, "sync")
    end)
end

local function dropsStep()
    if not next(liveDrops) then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    for drop, key in pairs(liveDrops) do
        if drop and drop.Parent then
            local pos = modelPos(drop)
            if pos and (pos - hrp.Position).Magnitude <= 15 then
                safeFire(R.AdminLive, "claim", key)
                task.wait(0.3)
            end
        else
            liveDrops[drop] = nil
        end
    end
end

local function teleportToNextDrop()
    local _, _, hrp = getChar()
    if not hrp then return end
    for drop, key in pairs(liveDrops) do
        if drop and drop.Parent then
            local pos = modelPos(drop)
            if pos then
                vStatus.Text = "Flying to drop: " .. tostring(key)
                safeTeleport(Vector3.new(pos.X, pos.Y + 3, pos.Z), pos.Y + 20)
                task.wait(0.5)
                safeFire(R.AdminLive, "claim", key)
                return true
            end
        end
    end
    return false
end

lastAxeTry = 0
local function axeStep()
    local now = os.clock()
    if now - lastAxeTry < 10 then return end
    lastAxeTry = now
    local lvl = math.floor(getAttr("AxeLevel"))
    local nextIdx = lvl + 1
    local def = AXES[nextIdx]
    if not def then return end
    local tp = getAttr("TimePoints")
    if tp >= def.Price then
        local res = safeInvoke(R.AxeShop, "Buy", nextIdx)
        if res then
            dbg("bought axe:", def.Name)
            notify("Upgrades", "Axe purchased: " .. def.Name, 3)
        end
    end
end

buyBusy = false
local function buyFruitStep()
    if buyBusy or isHoldingFruit() then return end
    local lobby = L.WS:FindFirstChild("Lobby")
    local conv = lobby and lobby:FindFirstChild("FruitConveyor")
    local fr = conv and conv:FindFirstChild("Fruits")
    if not fr then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    local best, bestD = nil, math.huge
    for _, f in ipairs(fr:GetChildren()) do
        local pr = f:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pr and pr.Enabled then
            local pos = modelPos(f)
            if pos then
                local d = (pos - hrp.Position).Magnitude
                local maxD = math.min(pr.MaxActivationDistance or 10, 12)
                if d < bestD and d <= maxD + 0.5 then best, bestD = { Prompt = pr, Pos = pos }, d end
            end
        end
    end
    if best then
        buyBusy = true
        task.spawn(function()
            drivePrompt(best.Prompt, CONVEYOR_BUY_HOLD + 0.2)
            task.wait(0.3)
            buyBusy = false
        end)
    end
end

lastSwing = 0

local function batStep()
    local now = os.clock()
    if now - lastSwing < BAT_COOLDOWN then return end
    local char, _, hrp = getChar()
    if not hrp then return end
    local bat = equipTaggedTool("EggGameBat")
    if not bat then return end
    local hitRadius = Config.MultiBat and (BAT_RANGE + 3) or (BAT_RANGE + 1)
    local enemies = {}
    for _, p in ipairs(L.Plr:GetPlayers()) do
        if p ~= L.P and p.Character then
            local ehrp = p.Character:FindFirstChild("HumanoidRootPart")
            local ehum = p.Character:FindFirstChildOfClass("Humanoid")
            if ehrp and ehum and ehum.Health > 0 then
                local d = (ehrp.Position - hrp.Position).Magnitude
                if d <= hitRadius then table.insert(enemies, p) end
            end
        end
    end
    if #enemies == 0 then return end
    lastSwing = now
    safeFire(R.BatSwing)
    task.wait(0.05)
    for _, e in ipairs(enemies) do
        safeFire(R.BatHit, e)
        dbg(string.format("bat hit %s", e.Name))
    end
end

local TRAINING_LEVELS = {
    {1,0},{30,2200},{90,25000},{240,350000},{450,5.3e6},{900,4.4e8},{1800,9.9e9},
    {4500,2.2e11},{12000,4.9e12},{24000,1.1e14},{48000,2.5e15},{480000,4.3e16},
    {4800000,2e20},{48000000,7e20},{4.8e8,3e21},{5e9,1.5e24},{4e10,1.5e25},
    {2e11,5e25},{1e12,1.5e26},{5e12,3e26},{2.5e15,5e27},{4e18,2e28},{5e21,6e28},
    {7e24,1.3e29},{1e28,2.6e29},{1.4e31,1e31},{1.96e34,4e31},{2.744e37,1.6e32},
    {5.49e41,4e32},{5.49e46,5e33},{1.1e47,7e33},{1.1e52,4e34},{2.2e52,5.6e34},
}
trainActive = false
lastTrainHit, lastTrainUpg = 0, 0

local function findTrainingSetup()
    local plot = getOwnPlot()
    if not plot then return nil, nil end
    local log = plot:FindFirstChild("TrainingLog", true)
    local sign = plot:FindFirstChild("TrainingSign", true)
    return log, sign
end

local function trainStep()
    if not Config.AutoTrain then trainActive = false return end
    local now = os.clock()
    local log, sign = findTrainingSetup()
    if not log or not log.Parent then
        trainActive = false
        return
    end
    trainActive = true
    local pos = modelPos(log)
    local char, _, hrp = getChar()
    if not pos or not hrp then return end
    if (pos - hrp.Position).Magnitude > 9 then
        vStatus.Text = "Flying to Training Log..."
        safeTeleport(Vector3.new(pos.X, pos.Y + 4, pos.Z), pos.Y + 25)
        return
    end
    if Config.AutoTrainUpg and now - lastTrainUpg > 6 and sign then
        lastTrainUpg = now
        local lvl = math.clamp(math.floor(getAttr("TrainingLevel")) + 1, 1, #TRAINING_LEVELS)
        local nextDef = TRAINING_LEVELS[math.min(lvl + 1, #TRAINING_LEVELS)]
        if nextDef and getCash() >= nextDef[2] then
            local prompt = sign:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt and prompt.Enabled then
                drivePrompt(prompt, 1.0)
                notify("Training", "Upgraded to level " .. (lvl + 1) .. " (+" .. fmtInt(nextDef[1]) .. " Force/hit)", 3)
                return
            end
        end
    end
    if now - lastTrainHit < 0.38 then return end
    lastTrainHit = now
    getAxeFast(char)
    local lvl = math.clamp(math.floor(getAttr("TrainingLevel")) + 1, 1, #TRAINING_LEVELS)
    vStatus.Text = ("Training Lv%d (+%s Force/hit, total %s)"):format(lvl, fmtInt(TRAINING_LEVELS[lvl][1]), fmtInt(getAttr("Force")))
    safeFire(R.TreeChop, log)
end

movement = { enabled = false, originalCollide = {} }
local tpwalkThread

local function applyNoclip(chr)
    for _, d in ipairs(chr:GetDescendants()) do
        if d:IsA("BasePart") then
            if movement.originalCollide[d] == nil then
                movement.originalCollide[d] = d.CanCollide
            end
            d.CanCollide = false
        end
    end
end

local function restoreCollide()
    for part, val in pairs(movement.originalCollide) do
        if part and part.Parent then part.CanCollide = val end
    end
    movement.originalCollide = {}
end

local function startTpwalk()
    if tpwalkThread then return end
    movement.enabled = true
    tpwalkThread = task.spawn(function()
        while movement.enabled do
            local chr, hum = getChar()
            if chr and hum and hum.Parent then
                hum.PlatformStand = false
                applyNoclip(chr)
                if hum.MoveDirection.Magnitude > 0 then
                    chr:TranslateBy(hum.MoveDirection * Config.TpwalkSpeed)
                end
            end
            L.Run.Heartbeat:Wait()
        end
    end)
end

local function stopTpwalk()
    movement.enabled = false
    tpwalkThread = nil
    restoreCollide()
end

infJumpConn = L.UIS.JumpRequest:Connect(function()
    if not Config.InfJump then return end
    local _, hum = getChar()
    if hum and hum.Health > 0 then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)
table.insert(cleanupTasks, function() if infJumpConn then infJumpConn:Disconnect() end end)

noclipConn = L.Run.Stepped:Connect(function()
    if not Config.NoclipEnabled then return end
    local chr = L.P.Character
    if chr then applyNoclip(chr) end
end)
table.insert(cleanupTasks, function() if noclipConn then noclipConn:Disconnect() end; restoreCollide() end)

moveConn = L.Run.Heartbeat:Connect(function()
    local _, hum = getChar()
    if hum then
        if Config.WalkSpeedEnabled and hum.WalkSpeed ~= Config.WalkSpeedValue then
            hum.WalkSpeed = Config.WalkSpeedValue
        end
        if Config.JumpPowerEnabled and hum.JumpPower ~= Config.JumpPowerValue then
            hum.JumpPower = Config.JumpPowerValue
        end
    end
end)
table.insert(cleanupTasks, function() if moveConn then moveConn:Disconnect() end end)

task.spawn(function()
    while true do
        task.wait(0.05)
        local ok, err = pcall(function()
            if Config.AutoTrain then
                trainStep()
            else
                trainActive = false
            end
            if Config.AutoChop and not isHoldingFruit() and not trainActive then
                chopStep()
            end
            giantChopStep()
            if Config.AutoPick and not isHoldingFruit() and not trainActive then
                pickStep()
            end
            if Config.AutoFeed and isHoldingFruit() and not trainActive then
                feedStep()
            end
            if Config.AutoHatch then
                hatchStep()
            end
            if Config.AutoBat then
                batStep()
            end
            if Config.AutoQuest then questStep() end
            if Config.AutoSpin then spinStep() end
            if Config.AutoDrops then dropsStep() end
            if Config.AutoAxe then axeStep() end
            if Config.AutoBuyFruit then buyFruitStep() end
        end)
        if not ok then dbg("farm loop error:", err) end
    end
end)

task.spawn(function()
    while true do
        task.wait(1)
        pcall(function()
            if Config.AutoFeed and isHoldingFruit() and not carryingNow then
                local dest = getDeliverTargetPos()
                local _, _, hrp = getChar()
                if dest and hrp and (dest - hrp.Position).Magnitude > 14 then
                    startCarryHover("autofeed")
                end
            end
        end)
    end
end)

hopping = false
local function fetchPublicServers()
    local okReq, res = pcall(function()
        return L.Http:RequestAsync({
            Url = ("https://games.roblox.com/v1/games/%d/servers/Public?limit=100&excludeFullGames=true"):format(game.PlaceId),
            Method = "GET",
        })
    end)
    if not okReq or not res or not res.Success then return nil end
    local okJson, data = pcall(function() return L.Http:JSONDecode(res.Body) end)
    if not okJson or type(data) ~= "table" or type(data.data) ~= "table" then return nil end
    local list = {}
    for _, s in ipairs(data.data) do
        if type(s.id) == "string" and s.id ~= game.JobId
            and (s.playing or 0) < (s.maxPlayers or 0) then
            table.insert(list, s.id)
        end
    end
    return list
end

local function serverHop()
    if hopping then return end
    hopping = true
    vStatus.Text = "Server hopping..."
    task.spawn(function()
        if safeFire(R.AfkHop) then
            task.wait(4)
        end
        local servers = fetchPublicServers()
        if servers and #servers > 0 then
            local jobId = servers[math.random(1, #servers)]
            local okTp = pcall(function()
                L.TP:TeleportToPlaceInstance(game.PlaceId, jobId, L.P)
            end)
            if okTp then return end
        end
        pcall(function() L.TP:Teleport(game.PlaceId, L.P) end)
    end)
    task.wait(3)
    hopping = false
end

local function sendWebhook(isTest)
    local url = Config.WebhookURL or ""
    if url == "" then
        if isTest then notify("Error", "Enter a webhook URL first!", 3) end
        return
    end
    local elapsed = os.time() - startTime
    local cash = getCash()
    local earned = startCash and (cash - startCash) or 0
    local mph = elapsed > 60 and math.floor((earned / elapsed) * 3600) or 0
    local title = isTest and "Test Webhook" or "PinatHub Status"
    local color = isTest and 16753920 or 11184810
    local payload = [[
    {
        "username": "PinatHub",
        "embeds": [{
            "title": "]]..title..[[",
            "color": ]]..color..[[,
            "fields": [
                { "name": "Elapsed Time", "value": "]]..fmtTime(elapsed)..[[", "inline": true },
                { "name": "Cash", "value": "$ ]]..fmtInt(cash)..[[", "inline": true },
                { "name": "Session Earned", "value": "$ ]]..fmtInt(earned)..[[", "inline": true },
                { "name": "Avg / Hour", "value": "$ ]]..fmtInt(mph)..[[", "inline": true },
                { "name": "TimePoints", "value": "]]..fmtInt(getAttr("TimePoints"))..[[", "inline": true },
                { "name": "Axe Level", "value": "]]..tostring(math.floor(getAttr("AxeLevel"))+1)..[[ / ]]..#AXES..[[", "inline": true },
                { "name": "Force", "value": "]]..fmtInt(getAttr("Force"))..[[", "inline": true },
                { "name": "Carrying", "value": "]]..tostring(L.P:GetAttribute("CarriedFruit") or "none")..[[", "inline": true },
                { "name": "Stats", "value": "Ping: ]]..getPing()..[[ms | FPS: ]]..lastFPS..[[", "inline": false }
            ],
            "footer": { "text": "PinatHub • Chop a Tree & Grow an Egg" }
        }]
    }
    ]]
    task.spawn(function()
        local requestFunc = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
        if requestFunc then
            pcall(function()
                requestFunc({
                    Url = url,
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = payload,
                })
            end)
            if isTest then notify("Webhook", "Test sent successfully!", 3) end
        else
            notify("Error", "Executor has no request function", 3)
        end
    end)
end

do
    local fruitList = {
        {"Apple", 1, 25, 7800}, {"Banana", 2, 150, 180000}, {"Strawberry", 3, 1000, 950000},
        {"Grapes", 4, 6500, 2400000}, {"Blackberry", 5, 108000, 6700000}, {"Pear", 6, 3750000, 18000000},
        {"Mango", 7, 208000000, 42000000}, {"Pepper", 8, 2100000000, 170000000},
        {"Pineapple", 9, 25000000000, 2100000000}, {"Watermelon", 10, 1310000000000, 4900000000},
        {"Dragonfruit", 11, 2.6e13, 10000000000}, {"Golden Apple", 12, 8e14, 20000000000},
        {"Golden Pepper", 13, 9.8e15, 2100000000000}, {"Starfruit", 14, 1.2e17, 2e13},
        {"Durian", 15, 1.5e18, 4e15}, {"Crystal Pomegranate", 16, 2e19, 1e17},
        {"Spirit Plum", 17, 4e20, 2e18}, {"Storm Cherry", 18, 8e20, 8e19},
        {"Coral Kiwi", 19, 3.2e22, 3.2e21}, {"Ember Fig", 20, 1.28e24, 1.28e23},
        {"Frost Peach", 21, 5.1e25, 5.1e24}, {"Star Coconut", 22, 2e27, 2.05e26},
        {"Brass Acorn", 23, 8e28, 8.192e27}, {"Chrome Cherry", 24, 3.2e29, 3.2768e28},
        {"Neon Berry", 25, 1.28e30, 1.31072e29}, {"Quantum Date", 26, 5.12e31, 5.24288e30},
        {"Plasma Lemon", 27, 5.12e33, 5.248e32}, {"Zero-G Melon", 28, 2.048e35, 2.0992e34},
        {"Quantum Berry", 28, 8.192e36, 8.3968e35},
    }
    for _, f in ipairs(fruitList) do FRUIT_XP[f[1]] = f[4] end
end

TIERS = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","Secret","Supreme","Celestial","Cosmic"}
TIER_XP = {Common=1000, Uncommon=540000, Rare=18000000, Epic=2.5e9, Legendary=1.25e11,
    Mythic=5.6e12, Secret=2.2e14, Supreme=1.2e18, Celestial=1e19}
HATCH_TIMES = {Common=10, Uncommon=25, Rare=75, Epic=300, Legendary=1800,
    Mythic=7200, Secret=14400, Supreme=21600, Celestial=28800, Cosmic=43200}
HATCH_TABLE = {
    Common = {80, 17, 2.5, 0.4, 0.08, 0.015, 0.004, 0.001, 0.0001},
    Uncommon = {40, 50, 8.5, 1.2, 0.25, 0.04, 0.008, 0.002, 0.0002},
    Rare = {15, 40, 38, 5.8, 1, 0.17, 0.03, 0.005, 0.0005},
    Epic = {5, 18, 44, 28, 4.2, 0.7, 0.09, 0.01, 0.001},
    Legendary = {1.5, 7, 22, 45, 21, 3, 0.45, 0.05, 0.005},
    Mythic = {0.5, 2.5, 9, 25, 45, 16, 1.8, 0.2, 0.01},
    Secret = {0.09, 0.68, 3, 9.4, 23.1, 37.58, 25, 1.1, 0.05},
    Supreme = {0.04, 0.27, 1.07, 4, 12.45, 26.67, 34.5, 20, 1},
    Celestial = {0.02, 0.1, 0.5, 2, 6, 15, 30, 31.38, 15},
}
PET_POOLS = {
    Common={"Chicken","Pigeon","Hamster","Bunny","Frog","Hedgehog"},
    Uncommon={"Goat","Cow","Cat","Goldenretriver","Pig","Sheep"},
    Rare={"Llama","Zebra","Kangaroo","Wolf","Capybara","Panda"},
    Epic={"Bear","Gorilla","Tiger","Lion","Crocodile","Rhino"},
    Legendary={"Elephant","Mamoth","Spinosaurus","T-rex","Triceratops","Saber Tiger"},
    Mythic={"Kitsune","Unicorn","Pegasus","Griffin","Sphinx","Yeti"},
    Secret={"Minotaur","Manticore","Cerberus","Hydra","Kraken","Basilisk"},
    Supreme={"Thunderbird","Simurgh","Firephoenix","Classicdragon","Leviathan","Fenrir"},
    Celestial={"Azure Dragon","White Tiger","Vermilion Bird","Black Tortoise","Qilin","Yellow Dragon"},
    Cosmic={"Void Megalodon","Nebula Serpent","Solar Scarab","Eclipse Dragon","Aurora Mantis","Galaxy Colossus"},
}
GEN2_PETS = {
    [23]={Legendary="Clockwork Fox",Mythic="Brass Owl",Secret="Copper Komodo",Supreme="Gearhorn Ram",Celestial="Piston Moose",Cosmic="Brass Behemoth"},
    [24]={Legendary="Neon Lynx",Mythic="Cyber Raven",Secret="Chrome Cobra",Supreme="Holo Manta",Celestial="Cyber Gargoyle",Cosmic="Glitch Wyrm"},
    [25]={Legendary="Mecha Hound",Mythic="Strike Wasp",Secret="Bulwark Pangolin",Supreme="Siege Stegosaur",Celestial="Fortress Crab",Cosmic="Omega Dragon"},
    [26]={Legendary="Overload Raiju",Mythic="Codex Coatl",Secret="Firewall Komainu",Supreme="Prototype Sleipnir",Celestial="Root Stag",Cosmic="Mainframe Dragon"},
    [27]={Legendary="Ramjet Aries",Mythic="Apogee Griffin",Secret="Scorpius Lancer",Supreme="Ursa Dreadnought",Celestial="Atlas Behemoth",Cosmic="Supernova Phoenix"},
    [28]={Legendary="Fractal Raptor",Mythic="Superposition Panther",Secret="Tesseract Rhino",Supreme="Singularity Silverback",Celestial="Wavefunction Kraken",Cosmic="Singularity Hydra"},
}
MUTATIONS = {
    {"Shiny", 0.02, 1.4}, {"Wet", 0.016667, 1.4}, {"Bloom", 0.015385, 1.6},
    {"Chocolate", 0.01625, 1.9}, {"Electric", 0.013333, 1.8}, {"Toxic", 0.01, 2.5},
    {"Gold", 0.008, 2}, {"Diamond", 0.003333, 4}, {"Volcanic", 0.004, 10},
    {"Frozen", 0.003333, 12}, {"Rainbow", 0.001667, 6}, {"Dark Matter", 0.001364, 10},
    {"Void", 0.001042, 20}, {"Astral", 8.68e-05, 40}, {"Nebula", 6.13e-05, 45},
    {"Divine", 4.34e-05, 50},
}
local EGGS = {
    {Key="Orchard", Name="Moss Egg", Tier="Common", Hatch=10, XP=1000, Zone=1},
    {Key="Seaside", Name="Sand Egg", Tier="Uncommon", Hatch=25, XP=540000, Zone=2},
    {Key="Petal", Name="Stone Egg", Tier="Uncommon", Hatch=31, XP=270000, Zone=3, Blend=0.4},
    {Key="Vineyard", Name="Wood Egg", Tier="Rare", Hatch=75, XP=18000000, Zone=4},
    {Key="Thornwood", Name="Water Egg", Tier="Rare", Hatch=114, XP=9000000, Zone=5, Blend=0.4},
    {Key="Sakura", Name="Ice Egg", Tier="Epic", Hatch=300, XP=2.5e9, Zone=6},
    {Key="LostIdol", Name="Slime Egg", Tier="Epic", Hatch=396, XP=1.25e9, Zone=7, Blend=0.4},
    {Key="Canyon", Name="Cloud Egg", Tier="Legendary", Hatch=1800, XP=1.25e11, Zone=8},
    {Key="Lagoon", Name="Amethyst Egg", Tier="Legendary", Hatch=2347, XP=6.25e10, Zone=9, Blend=0.4},
    {Key="Harvest", Name="Storm Egg", Tier="Mythic", Hatch=7200, XP=5.6e12, Zone=10},
    {Key="Dragonfire",Name="Lava Egg", Tier="Mythic", Hatch=8818, XP=2.8e12, Zone=11, Blend=0.4},
    {Key="Sanctum", Name="Obsidian Egg", Tier="Secret", Hatch=14400, XP=2.2e14, Zone=12},
    {Key="Cloudspire",Name="Aurora Egg", Tier="Secret", Hatch=17636, XP=1.1e14, Zone=13, Blend=0.4},
    {Key="Starfall", Name="Abyss Egg", Tier="Supreme", Hatch=21600, XP=1.2e18, Zone=14},
    {Key="Imperial", Name="Astral Egg", Tier="Celestial", Hatch=28800, XP=1e19, Zone=15},
    {Key="Crystal", Name="Crystal Egg", Tier="Celestial", Hatch=32400, XP=1e20, Zone=16, Chances={0.01,0.05,0.3,1.2,4,11,28,33.44,22}},
    {Key="Spirit", Name="Spirit Egg", Tier="Celestial", Hatch=36000, XP=2.4e21, Zone=17, Chances={0,0,0.1,0.4,2,7.5,25,35,30}},
    {Key="Thunder", Name="Thunder Egg", Tier="Celestial", Hatch=36000, XP=1.35e23, Zone=18, Chances={0,0,0,0.2,1,4,18,35,41.3,0.5}},
    {Key="Coral", Name="Coral Egg", Tier="Celestial", Hatch=36000, XP=7.7e24, Zone=19, Chances={0,0,0,0,0.5,2.5,13,33.5,49.5,1}},
    {Key="Ember", Name="Ember Egg", Tier="Celestial", Hatch=36000, XP=4.3e26, Zone=20, Chances={0,0,0,0,0,1.5,8,29.5,59,2}},
    {Key="Glacier", Name="Glacier Egg", Tier="Celestial", Hatch=36000, XP=2.5e28, Zone=21, Chances={0,0,0,0,0,0.5,4.5,25,66,4}},
    {Key="Nova", Name="Nova Egg", Tier="Celestial", Hatch=36000, XP=1.5e30, Zone=22, Chances={0,0,0,0,0,0,3,21,61,15}},
    {Key="Steam", Name="Steam Egg", Tier="Celestial", Hatch=36000, XP=1.05e32, Zone=23, Gen2=true, Chances={0,0,0,0,30,25,20,13,8,4}},
    {Key="Neon", Name="Neon Egg", Tier="Celestial", Hatch=36000, XP=8.4e33, Zone=24, Gen2=true, Chances={0,0,0,0,34,26,19,11,7,3}},
    {Key="Mecha", Name="Mecha Egg", Tier="Celestial", Hatch=36000, XP=1.87e35, Zone=25, Gen2=true, Chances={0,0,0,0,38,27,18,9,6,2}},
    {Key="Cyber", Name="Cyber Egg", Tier="Celestial", Hatch=43200, XP=1.34e37, Zone=26, Gen2=true, Chances={0,0,0,0,42,28,17,7,4.5,1.5}},
    {Key="Orbit", Name="Orbit Egg", Tier="Celestial", Hatch=48600, XP=1.07e39, Zone=27, Gen2=true, Chances={0,0,0,0,46,29,16,5,2.9,1.1}},
    {Key="Quantum", Name="Quantum Egg", Tier="Celestial", Hatch=54000, XP=3.8912e41, Zone=28, Gen2=true, Chances={0,0,0,0,50,30,14,3.4,1.8,0.8}},
    {Key="Primal", Name="Primal Egg", Tier="Cosmic", Hatch=108000,XP=0, Zone=0, Primal=true},
    {Key="Christmas", Name="Christmas Egg", Tier="Mythic", Hatch=10, XP=0, Zone=0, Christmas=true},
}
CHRISTMAS_PETS = {
    {"Lobo", "Mythic", 50}, {"Golem Natalino", "Secret", 30},
    {"Arvore Natalina", "Supreme", 14}, {"Cervoclop", "Celestial", 5.5}, {"Krampus", "Cosmic", 0.5},
}
TITAN_PETS = {
    {"Glacier Titan", "Legendary", 40}, {"Tempest Titan", "Mythic", 25},
    {"Verdant Titan", "Secret", 15}, {"Inferno Titan", "Supreme", 10},
    {"Aurora Titan", "Celestial", 7}, {"Cosmos Titan", "Cosmic", 3},
}
local MOUNT_CATALOG = {
    {"Pony", 1.1, 50000}, {"Ostrich", 1.3, 5000000}, {"Stag", 1.5, 500000000},
    {"WarBoar", 1.7, 50000000000}, {"ShadowPanther", 1.9, 5e12}, {"FlameSteed", 2.1, 5e14},
    {"AbyssScorpion", 2.3, 5e16}, {"FrostSabertooth", 2.5, 5e19}, {"MagmaDrake", 2.75, 5e21},
    {"CelestialAlicorn", 3, 2e25}, {"WarRhino", 3.25, 1.2e33},
    {"GrizzlyBear", 3.5, 1.2e34}, {"WoollyMammoth", 3.75, 1.8e34},
}
local ZONE_HEALTH = {
    225, 450, 940000, 3.7e6, 1.6e7, 6.55e7, 2.3e8, 1.69e9, 6.55e10, 2.3e11,
    6.55e11, 1.8e12, 3.7e13, 1e16, 1e17, 1.4e19, 2.35e21, 3.5e24, 5.3e27, 8e30,
    1.2e34, 1.8e37, 2.7e40, 4.05e43, 6.075e46, 2.11e51, 8.21e56, 1.97e62,
}
local ZONE_NAMES = {
    "Apple Orchard", "Banana Beach", "Strawberry Garden", "Grape Vineyard", "Bramble Woods",
    "Zen Garden", "Mango Jungle", "Pepper Canyon", "Pineapple Island", "Watermelon Farm",
    "Dragon Volcano", "Golden Temple", "Sky Kingdom", "Starfall Orchard", "Celestial Palace",
    "Crystal Roots", "Spirit Forest", "Thunder Peaks", "Abyssal Reef", "Ember Wastes",
    "Frozen Throne", "Cosmic Gate", "Steam Factory", "Neon City", "Mecha Fortress",
    "Cyber Lab", "Orbital Station", "Quantum Core",
}

_recCache = {}
zoneRecommended = function(zone)
    if zone == 2 then return 900 end
    if _recCache[zone] then return _recCache[zone] end
    local hp = ZONE_HEALTH[zone]
    if not hp then return math.huge end
    local rec = hp / (30 / 0.35 * (1 + 0.10 * (2 - 1)))
    local mag = (rec > 0) and math.floor(math.log10(rec)) or 0
    local sig = 10 ^ math.max(mag - 1, 0)
    rec = math.ceil(rec / sig - 1e-9) * sig
    _recCache[zone] = rec
    return rec
end

bestZoneForForce = function(force)
    local best = 1
    for z = #ZONE_HEALTH, 1, -1 do
        if force >= zoneRecommended(z) then best = z break end
    end
    return best
end

curtainClosed = function()
    local treesMod = EggGame:FindFirstChild("Trees")
    return treesMod ~= nil and treesMod:GetAttribute("CurtainClosed") == true
end

treeTooStrong = function(treeModel, force)
    if not Config.SmartFarm then return false end
    local z = tonumber(treeModel:GetAttribute("Zone"))
    if not z then return false end
    return force < zoneRecommended(z)
end

local function eggByKey(key)
    for _, e in ipairs(EGGS) do if e.Key == key then return e end end
    return nil
end

local function eggTierChances(egg)
    local out = {}
    if egg.Chances then
        local total = 0
        for _, v in ipairs(egg.Chances) do total = total + v end
        for i, v in ipairs(egg.Chances) do out[i] = (total > 0) and (v / total * 100) or 0 end
        return out
    end
    local base = HATCH_TABLE[egg.Tier] or HATCH_TABLE.Common
    for i, v in ipairs(base) do out[i] = v end
    if egg.Blend then
        local ti = 0
        for i, t in ipairs(TIERS) do if t == egg.Tier then ti = i break end end
        local nextT = HATCH_TABLE[TIERS[math.min(ti + 1, #TIERS)]] or base
        local nextTotal, baseTotal = 0, 0
        for _, v in ipairs(nextT) do nextTotal = nextTotal + v end
        for _, v in ipairs(base) do baseTotal = baseTotal + v end
        for i = 1, #base do
            local b = base[i] / baseTotal
            local n = (nextT[i] or 0) / (nextTotal > 0 and nextTotal or 1)
            out[i] = ((1 - egg.Blend) * b + egg.Blend * n) * 100
        end
    end
    return out
end

local function speciesFor(egg, tier)
    if egg.Primal then
        for _, tp in ipairs(TITAN_PETS) do if tp[2] == tier then return { tp[1] } end end
        return {}
    end
    if egg.Christmas then
        local out = {}
        for _, cp in ipairs(CHRISTMAS_PETS) do if cp[2] == tier then table.insert(out, cp[1]) end end
        return out
    end
    if egg.Gen2 then
        local z = GEN2_PETS[egg.Zone]
        return { z[tier] }
    end
    return PET_POOLS[tier] or {}
end

local function fmtOneIn(oneIn)
    if oneIn >= 1e15 then return string.format("%.2f Quadrillion", oneIn / 1e15) end
    if oneIn >= 1e12 then return string.format("%.2f Trillion", oneIn / 1e12) end
    if oneIn >= 1e9 then return string.format("%.2f Billion", oneIn / 1e9) end
    if oneIn >= 1e6 then return string.format("%.2f Million", oneIn / 1e6) end
    if oneIn >= 1000 then return string.format("%.1fK", oneIn / 1000) end
    return string.format("%.1f", oneIn)
end

local function predictorSummary(eggKey, luckMult)
    local egg = eggByKey(eggKey)
    if not egg then return "Unknown egg" end
    local chances = eggTierChances(egg)
    local lines = {}
    table.insert(lines, ("EGG: %s  (Zone %s%s)"):format(egg.Name, tostring(egg.Zone), egg.Gen2 and " • Gen2" or ""))
    if egg.Hatch and egg.Hatch > 0 then
        table.insert(lines, ("Hatch time: %s  |  XP to hatch: %s"):format(fmtTime(egg.Hatch), fmtInt(egg.XP)))
    end
    local tierLine = {}
    for i, pct in ipairs(chances) do
        if pct > 0 and TIERS[i] then
            table.insert(tierLine, ("%s %.4g%%"):format(TIERS[i], pct))
        end
    end
    table.insert(lines, "Tier chances: " .. table.concat(tierLine, " | "))
    local rarestIdx = 0
    for i = #chances, 1, -1 do
        if chances[i] > 0 then rarestIdx = i break end
    end
    if rarestIdx > 0 and TIERS[rarestIdx] then
        local tier = TIERS[rarestIdx]
        local species = speciesFor(egg, tier)
        local baseOneIn = 100 / (chances[rarestIdx] * #species)
        table.insert(lines, ("Rarest tier: %s (%d species, equal weights)"):format(tier, #species))
        for _, sp in ipairs(species) do
            table.insert(lines, ("  %s: 1 in %s"):format(sp, fmtOneIn(baseOneIn)))
        end
        local luck = luckMult or 1
        local divineOneIn = baseOneIn / ((MUTATIONS[16][2]) * luck)
        table.insert(lines, ("  + Divine mutation: 1 in %s"):format(fmtOneIn(divineOneIn)))
        table.insert(lines, ("  + Nebula mutation: 1 in %s"):format(fmtOneIn(baseOneIn / (MUTATIONS[15][2] * luck))))
        table.insert(lines, string.format("  + Giant egg: 1 in %.1f (3%% base roll, size 100%%-1000%%)", 1 / 0.03))
    end
    local liveFolder = RS:FindFirstChild("AdminLive")
    if liveFolder then
        local lt = liveFolder:GetAttribute("LuckTimes")
        local le = liveFolder:GetAttribute("LuckEnds")
        if type(lt) == "number" and lt > 1 and type(le) == "number" and le > workspace:GetServerTimeNow() then
            table.insert(lines, ("ACTIVE LUCK BOOST: x%s (mutation rolls) — %s left")
                :format(tostring(lt), fmtTime(math.floor(le - workspace:GetServerTimeNow()))))
        else
            table.insert(lines, "Luck boost: none active")
        end
    end
    return table.concat(lines, "\n")
end

local function simulateRoll(eggKey)
    local egg = eggByKey(eggKey)
    if not egg then return "Unknown egg" end
    local rnd = Random.new()
    local tier, species
    if egg.Christmas then
        local r = rnd:NextNumber(0, 100)
        local acc = 0
        for _, cp in ipairs(CHRISTMAS_PETS) do
            acc = acc + cp[3]
            if r <= acc then tier, species = cp[2], cp[1] break end
        end
        tier = tier or "Cosmic"; species = species or "Krampus"
    elseif egg.Primal then
        local r = rnd:NextNumber(0, 100)
        local acc = 0
        for _, tp in ipairs(TITAN_PETS) do
            acc = acc + tp[3]
            if r <= acc then tier, species = tp[2], tp[1] break end
        end
        tier = tier or "Cosmic"; species = species or "Cosmos Titan"
    else
        local chances = eggTierChances(egg)
        local r = rnd:NextNumber(0, 100)
        local acc = 0
        for i, pct in ipairs(chances) do
            acc = acc + pct
            if r <= acc then tier = TIERS[i] break end
        end
        tier = tier or TIERS[1]
        local pool = speciesFor(egg, tier)
        species = (pool and #pool > 0) and pool[rnd:NextInteger(1, #pool)] or "?"
    end
    local muts = {}
    for i = #MUTATIONS, 1, -1 do
        if rnd:NextNumber(0, 1) < MUTATIONS[i][2] then table.insert(muts, MUTATIONS[i][1]) end
    end
    local giant = 0
    if egg.Christmas then
        if rnd:NextNumber(0, 1) < 0.4 then
            giant = 100
        end
    elseif rnd:NextNumber(0, 1) < 0.03 then
        giant = math.clamp(math.floor((100 - math.log(1 - rnd:NextNumber()) * 100 / math.log(2.1)) / 10 + 0.5) * 10, 100, 1000)
    end
    local mutStr = (#muts > 0) and table.concat(muts, "+") or "Normal"
    local giantStr = giant > 0 and (" Giant " .. giant .. "%") or ""
    return ("ROLL RESULT: %s • %s • %s%s"):format(tier, species, mutStr, giantStr)
end

local function getOwnEggsInfo()
    local out = {}
    local plots = L.WS:FindFirstChild("Plots")
    if not plots then return out end
    local uid = L.P.UserId
    local nowOk, now = pcall(function() return workspace:GetServerTimeNow() end)
    if not nowOk then now = os.time() end
    for _, plot in ipairs(plots:GetChildren()) do
        local eggs = plot:FindFirstChild("Eggs")
        if eggs then
            for _, egg in ipairs(eggs:GetChildren()) do
                if egg:GetAttribute("OwnerUserId") == uid then
                    local gs = egg:GetAttribute("GrowStart")
                    local gsec = egg:GetAttribute("GrowSeconds")
                    local pct, left = 0, 0
                    if type(gs) == "number" and type(gsec) == "number" and gsec > 0.01 then
                        pct = math.clamp((now - gs) / gsec, 0, 1)
                        left = math.max(0, gsec - (now - gs))
                    end
                    table.insert(out, {
                        Model = egg,
                        EggId = tostring(egg:GetAttribute("EggId") or "?"),
                        Ready = egg:GetAttribute("Ready") == true,
                        Pct = pct,
                        Left = left,
                    })
                end
            end
        end
    end
    return out
end

lastGarden, lastXmas, lastMount, lastMoon, lastTitan = 0, 0, 0, 0, 0

local function gardenStep()
    local now = os.clock()
    if now - lastGarden < 10 then return end
    lastGarden = now
    if EggGame:GetAttribute("GardenOn") ~= true then return end
    for _, sign in ipairs(L.CS:GetTagged("GardenSign")) do
        if sign:GetAttribute("OwnerUserId") == L.P.UserId then
            local kind = sign:GetAttribute("Kind")
            local level = sign:GetAttribute("Level") or 0
            local unlocked = sign:GetAttribute("Unlock") == true
            local price = sign:GetAttribute("Price") or 0
            local tp = getAttr("TimePoints")
            if kind and tp >= price then
                local op = unlocked and "Upgrade" or "Unlock"
                local res = safeInvoke(R.Garden, op, kind, level + 1)
                if res ~= nil then
                    dbg("garden", op, kind)
                    notify("Garden", op .. ": " .. tostring(kind) .. " lvl " .. tostring(level + 1), 3)
                end
                task.wait(0.3)
            end
        end
    end
end

local function xmasShopStep()
    local now = os.clock()
    if now - lastXmas < 15 then return end
    lastXmas = now
    if not R.ChristmasShop then return end
    local state = safeInvoke(R.ChristmasShop, "state")
    if type(state) ~= "table" or state.Active ~= true then return end
    local chocolate = tonumber(state.Chocolate) or getAttr("Chocolate")
    local buys = {
        { kind = "Mount", key = "ChristmasReindeer", price = 250 },
        { kind = "BaseSkin", key = "Christmas", price = 150 },
        { kind = "Axe", key = "Christmas", price = 100 },
    }
    for _, b in ipairs(buys) do
        if chocolate >= b.price then
            local res = safeInvoke(R.ChristmasShop, "buy", b.kind, b.key)
            if type(res) == "table" and res.Chocolate then chocolate = res.Chocolate end
            notify("Christmas Shop", "Bought " .. tostring(b.key), 3)
            task.wait(0.5)
        end
    end
end

local function mountBonusOf(key)
    for _, m in ipairs(MOUNT_CATALOG) do
        if m[1] == key then return m[2], m[3] end
    end
    return nil
end

local function ownedMounts()
    local owned = {}
    local csv = L.P:GetAttribute("MountsOwned")
    if type(csv) == "string" and #csv > 0 then
        for key in csv:gmatch("[^,]+") do owned[key] = true end
    end
    return owned
end

local function equipBestMount()
    local best, bestBonus = nil, 0
    for key in pairs(ownedMounts()) do
        local bonus = mountBonusOf(key)
        if bonus and bonus > bestBonus then best, bestBonus = key, bonus end
    end
    if best and L.P:GetAttribute("EquippedMount") ~= best then
        safeInvoke(R.MountShop, "Equip", best)
        return best
    end
    return nil
end

local function mountStep()
    local now = os.clock()
    if now - lastMount < 12 then return end
    lastMount = now
    if Config.AutoMount then
        local lobby = L.WS:FindFirstChild("Lobby")
        local shop = lobby and lobby:FindFirstChild("MountShop")
        local onSale = shop and shop:GetAttribute("OnSale")
        if type(onSale) == "string" then
            local cash = getCash()
            local bestBuy, bestBonus = nil, 0
            for key in onSale:gmatch("[^,]+") do
                local bonus, price = mountBonusOf(key)
                if bonus and price <= cash and bonus > bestBonus then
                    bestBuy, bestBonus = key, bonus
                end
            end
            if bestBuy then
                safeInvoke(R.MountShop, "Buy", bestBuy)
                notify("Mount Shop", "Bought: " .. bestBuy, 3)
                task.wait(1)
            end
        end
    end
    equipBestMount()
end

local function findMoonEggs()
    local out = {}
    for _, top in ipairs(L.WS:GetChildren()) do
        local m = top:FindFirstChild("MoonEgg", true)
        if m then table.insert(out, m) end
    end
    return out
end

local function moonEggStep()
    local now = os.clock()
    if now - lastMoon < 15 then return end
    lastMoon = now
    local okNow, srvNow = pcall(function() return workspace:GetServerTimeNow() end)
    if not okNow then srvNow = os.time() end
    for _, egg in ipairs(findMoonEggs()) do
        local owner = egg:GetAttribute("Owner")
        local ends = egg:GetAttribute("Ends")
        local opening = egg:GetAttribute("Opening")
        if owner == L.P.UserId and type(ends) == "number" and not opening and ends <= srvNow then
            local pos = modelPos(egg)
            local _, _, hrp = getChar()
            if pos and hrp then
                if (pos - hrp.Position).Magnitude <= 14 then
                    safeFire(R.MoonEgg, "open")
                    notify("Moon Egg", "Moon Egg opened!", 3)
                elseif Config.FlyToTree then
                    vStatus.Text = "Flying to Moon Egg..."
                    safeTeleport(Vector3.new(pos.X, pos.Y + 4, pos.Z), pos.Y + 25)
                end
            end
        end
    end
end

TITAN_SPOT = Vector3.new(70, 0, 0)
local function titanFightStep()
    if not Config.TitanFight then return end
    local now = os.clock()
    if now - lastTitan < BAT_COOLDOWN then return end
    local giant = RS:FindFirstChild("GiantEgg")
    if not giant then return end
    local fightFrom = giant:GetAttribute("FightFrom")
    local phase = giant:GetAttribute("Phase")
    if type(fightFrom) ~= "number" or fightFrom <= 0 then return end
    if phase ~= "Titan" and phase ~= "Boost" then return end
    local _, _, hrp = getChar()
    if not hrp then return end
    if (hrp.Position - TITAN_SPOT).Magnitude > 26 then
        if Config.FlyToTree and not flyBusy then
            flyBusy = true
            task.spawn(function()
                safeTeleport(TITAN_SPOT + Vector3.new(0, 4, 0), TITAN_SPOT.Y + 30)
                task.wait(0.5)
                flyBusy = false
            end)
        end
        return
    end
    equipTaggedTool("EggGameBat")
    lastTitan = now
    safeFire(R.BatSwing)
end

hatchLog = {}
passiveXP = 0
passiveWindowStart = os.clock()

pcall(function()
    if R.HatchReveal then
        R.HatchReveal.OnClientEvent:Connect(function(payload)
            if type(payload) == "table" and type(payload.species) == "string" then
                local mut = (type(payload.mutation) == "string" and payload.mutation ~= "") and payload.mutation or "Normal"
                local giant = tonumber(payload.giant) or 0
                table.insert(hatchLog, 1, ("%s • %s%s%s"):format(
                    tostring(payload.species),
                    mut,
                    giant > 0 and (" • Giant " .. tostring(giant) .. "%") or "",
                    payload.eggTier and (" (from " .. tostring(payload.eggTier) .. ")") or ""))
                if #hatchLog > 6 then table.remove(hatchLog) end
            end
        end)
    end
end)
pcall(function()
    if R.EggXPGain then
        R.EggXPGain.OnClientEvent:Connect(function(_, _, xp, isFruit)
            if not isFruit and type(xp) == "number" then
                passiveXP = passiveXP + xp
            end
        end)
    end
end)

local function passiveXPPerSec()
    local elapsed = os.clock() - passiveWindowStart
    if elapsed < 30 then return 0 end
    return passiveXP / elapsed
end

local function questsText()
    local raw = L.P:GetAttribute("Quests")
    if type(raw) ~= "string" then return "No quest data" end
    local ok, list = pcall(function() return L.Http:JSONDecode(raw) end)
    if not ok or type(list) ~= "table" then return "No quest data" end
    local lines = {}
    local count = 0
    for _, q in ipairs(list) do
        if type(q) == "table" and q.id then
            count = count + 1
            if count <= 6 then
                local prog = tonumber(q.p) or 0
                local goal = tonumber(q.g) or 1
                local done = q.done and " [DONE]" or ""
                table.insert(lines, ("%s: %s/%s%s"):format(tostring(q.id), fmtInt(prog), fmtInt(goal), done))
            end
        end
    end
    if #lines == 0 then return "No active quests" end
    table.insert(lines, string.format("(%d quests tracked)", count))
    return table.concat(lines, "\n")
end

local function leaderboardText()
    local folder = RS:FindFirstChild("Leaderboards")
    if not folder then return "Leaderboards not loaded" end
    local lines = {}
    for _, key in ipairs({ "CashEarned", "PlayTime" }) do
        local raw = folder:GetAttribute(key) or folder:GetAttribute(key .. "_F2P")
        local ok, data = pcall(function() return L.Http:JSONDecode(raw) end)
        if ok and type(data) == "table" then
            local top = {}
            for i = 1, math.min(3, #data) do
                local e = data[i]
                if type(e) == "table" then
                    table.insert(top, ("#%d %s (%s)"):format(i, tostring(e.name or e.Name or "?"), fmtInt(tonumber(e.value or e.Value or e.cash or 0))))
                end
            end
            if #top > 0 then
                table.insert(lines, key .. ": " .. table.concat(top, " | "))
            end
        end
    end
    if #lines == 0 then return "Leaderboard data empty" end
    return table.concat(lines, "\n")
end

local function ownEggsText()
    local eggs = getOwnEggsInfo()
    if #eggs == 0 then return "No eggs on your plot" end
    local lines = {}
    for _, e in ipairs(eggs) do
        if e.Ready then
            table.insert(lines, ("%s: READY TO HATCH!"):format(e.EggId))
        else
            table.insert(lines, ("%s: %d%% — %s left"):format(e.EggId, math.floor(e.Pct * 100), fmtTime(math.floor(e.Left))))
        end
    end
    return table.concat(lines, "\n")
end

local function gardenText()
    local lines = {}
    for _, sign in ipairs(L.CS:GetTagged("GardenSign")) do
        if sign:GetAttribute("OwnerUserId") == L.P.UserId then
            table.insert(lines, ("%s: lvl %s, price %s TimePoints%s")
                :format(tostring(sign:GetAttribute("Kind") or "?"),
                    tostring(sign:GetAttribute("Level") or 0),
                    fmtInt(tonumber(sign:GetAttribute("Price")) or 0),
                    sign:GetAttribute("Unlock") == true and " [unlocked]" or " [locked]"))
        end
    end
    if #lines == 0 then return "No garden signs owned (or Garden off)" end
    return table.concat(lines, "\n")
end

local Window = HostUI:CreateWindow({
    Title = "PinatHub",
    SubTitle = "Chop a Tree & Grow an Egg",
    Description = "Chop • Grow • Hatch — full auto",
    TabWidth = 140,
    SizeUi = UDim2.fromOffset(targetWidth, targetHeight),
    Size = UDim2.fromOffset(targetWidth, targetHeight),
    Acrylic = true,
    Theme = "Darker",
    Style = "Sidebar",
    MinimizeKey = Enum.KeyCode.RightControl,
})

injectPinatStyling()

StatTab = Window:AddTab({ Title = "Statistic", Icon = "home", Color = "Aqua", Description = "Runtime statistics." })
FarmTab = Window:AddTab({ Title = "Farm", Icon = "crosshair", Color = "Yellow", Description = "Chop, pick, feed, hatch — full auto loop." })
CombatTab = Window:AddTab({ Title = "Combat", Icon = "sword", Color = "Sunset", Description = "Bat automation (PvP / Titan)." })
UpgradeTab = Window:AddTab({ Title = "Upgrades", Icon = "arrow-up", Color = "Emerald", Description = "Axe, quests, spins and drops." })
TpTab = Window:AddTab({ Title = "Teleports", Icon = "compass", Color = "Sky", Description = "Zone and landmark warps." })
VisualTab = Window:AddTab({ Title = "Visuals", Icon = "eye", Color = "Violet", Description = "Movement and performance." })
HookTab = Window:AddTab({ Title = "Webhook", Icon = "link", Color = "Sky", Description = "Discord webhook notifications." })
SettingsTab = Window:AddTab({ Title = "Settings", Icon = "settings", Color = "Violet", Description = "Config manager and hub controls." })

StatSec = StatTab:AddSection({ Title = "Overview", Name = "StatOverview" })
pElapsed = StatSec:AddParagraph({ Title = "Elapsed Time", Content = "00:00:00" })
pCash = StatSec:AddParagraph({ Title = "Cash", Content = "Loading..." })
pEarned = StatSec:AddParagraph({ Title = "Session Earned", Content = "Loading..." })
pPoints = StatSec:AddParagraph({ Title = "TimePoints", Content = "Loading..." })
pAxe = StatSec:AddParagraph({ Title = "Axe / Force", Content = "Loading..." })
pCarry = StatSec:AddParagraph({ Title = "Carrying", Content = "none" })
pPingFps = StatSec:AddParagraph({ Title = "Ping / FPS", Content = "Loading..." })
pStatus = StatSec:AddParagraph({ Title = "Farm Status", Content = "Idle" })

local function setPara(p, title, content)
    if not p then return end
    local text = tostring(content or "")
    if p.Set then pcall(function() p:Set(text) end)
    elseif p.SetDesc then pcall(function() p:SetDesc(text) end) end
end

FarmSec = FarmTab:AddSection({ Title = "Auto Farm", Name = "FarmCtrl" })
FarmSec:AddToggle({ Title = "Auto Chop Trees", Name = "AutoChop", Default = false,
    Description = "Fires TreeChop on the nearest standing tree every 0.38s (auto-equips your axe).",
    Callback = function(v) Config.AutoChop = v; vStatus.Text = v and "Chopping..." or "Idle" end })
FarmSec:AddToggle({ Title = "Auto Pick Ground Fruit", Name = "AutoPick", Default = false,
    Description = "Drives the fruit pickup prompt (hold 0.5s) on GroundFruits near you.",
    Callback = function(v) Config.AutoPick = v end })
FarmSec:AddToggle({ Title = "Auto Feed Egg", Name = "AutoFeed", Default = false,
    Description = "Drives EggPrompt on your plot to feed carried fruit into your egg.",
    Callback = function(v) Config.AutoFeed = v end })
FarmSec:AddToggle({ Title = "Auto Hatch Egg", Name = "AutoHatch", Default = false,
    Description = "Fires HatchEgg on your Ready eggs (auto-equips a tool first).",
    Callback = function(v) Config.AutoHatch = v end })

FlySec = FarmTab:AddSection({ Title = "Movement Assist", Name = "FarmFly" })
FlySec:AddToggle({ Title = "Deliver Fruit @ Conveyor (Lobby)", Name = "DeliverConveyor", Default = true,
    Description = "Carried fruit goes to the FruitConveyor lobby spot (87.1, 3.4, -14.8) — NOT your base. Off = deliver to your egg (old way).",
    Callback = function(v) Config.DeliverConveyor = v end })
FlySec:AddToggle({ Title = "Fly Carry (hover to delivery)", Name = "FlyCarry", Default = true,
    Description = "When carrying fruit: floats at height 25 and glides to the delivery spot automatically.",
    Callback = function(v) Config.FlyCarry = v end })
FlySec:AddToggle({ Title = "Fly To Trees / Fruit", Name = "FlyToTree", Default = false,
    Description = "Tweens you to the nearest tree or ground fruit when nothing is in reach.",
    Callback = function(v) Config.FlyToTree = v end })
FlySec:AddToggle({ Title = "Chop Giant (Christmas) Tree", Name = "ChopGiant", Default = false,
    Description = "Fires GiantTree 'Chop' while inside 40 studs of the giant tree when the session is open.",
    Callback = function(v) Config.ChopGiantTree = v end })

FlySec:AddButton({ Title = "Rescan Tree Zones", Name = "RescanZones",
    Description = "Rebuilds the zone list from workspace.Lobby.TreeZones.",
    Callback = function()
        local list = rescanZones()
        notify("Farm", #list .. " tree zones found", 3)
    end })

task.spawn(function()
    for i = 1, 20 do
        if #rescanZones() > 0 then break end
        task.wait(1)
    end
    if #farmZones == 0 then return end
    local names = { "All Zones (nearest)" }
    for _, z in ipairs(farmZones) do table.insert(names, z.Name) end
    selectedZone = nil
    pcall(function()
        FlySec:AddDropdown({ Title = "Farming Zone", Name = "FarmZone", Options = names, Values = names,
            Default = names[1], Description = "Limit auto chop to a specific tree zone.",
            Callback = function(v)
                local key = type(v) == "table" and v[1] or tostring(v)
                selectedZone = (key == names[1]) and nil or key
            end })
    end)
end)

CombatSec = CombatTab:AddSection({ Title = "Bat Combat", Name = "CombatCtrl" })
CombatSec:AddToggle({ Title = "Auto Bat (swing + hit)", Name = "AutoBat", Default = false,
    Description = "Auto-equips your Bat and fires BatSwing + BatHit on players within 7 studs (1s cooldown).",
    Callback = function(v) Config.AutoBat = v end })
CombatSec:AddButton({ Title = "Teleport to Giant Tree", Name = "TpGiant",
    Description = "Warps to the giant egg / titan arena (-47.32, 0, 0) — land bat hits there to fight the Titan.",
    Callback = function()
        safeTeleport(Vector3.new(GIANT_TREE_CENTER.X, 4, GIANT_TREE_CENTER.Z), 30)
        notify("Combat", "Warped to Giant Tree arena", 3)
    end })

AxeSec = UpgradeTab:AddSection({ Title = "Axe Shop", Name = "AxeSec" })
AxeSec:AddToggle({ Title = "Auto Upgrade Axe", Name = "AutoAxe", Default = false,
    Description = "Buys the next axe automatically when you have enough TimePoints.",
    Callback = function(v) Config.AutoAxe = v end })
AxeSec:AddButton({ Title = "Buy Next Axe Now", Name = "BuyAxeNow", Description = "Buys AxeLevel + 1 immediately.",
    Callback = function()
        local lvl = math.floor(getAttr("AxeLevel"))
        local def = AXES[lvl + 1]
        if not def then notify("Axe", "Max axe reached!", 3) return end
        local res = safeInvoke(R.AxeShop, "Buy", lvl + 1)
        notify("Axe", res and ("Bought: " .. def.Name) or "Failed (not enough TimePoints or order locked)", 3)
    end })
AxeSec:AddButton({ Title = "Equip Candy Cane Axe", Name = "EquipCandy", Description = "Equips the special Christmas axe (if owned).",
    Callback = function()
        local res = safeInvoke(R.AxeShop, "EquipSpecial", "Christmas")
        notify("Axe", res ~= nil and "Candy Cane Axe equipped!" or "Not owned / failed", 3)
    end })

ClaimSec = UpgradeTab:AddSection({ Title = "Auto Claim", Name = "ClaimSec" })
ClaimSec:AddToggle({ Title = "Auto Claim Quests", Name = "AutoQuest", Default = false,
    Description = "Reads the Quests attribute and fires ClaimQuest for every finished quest.",
    Callback = function(v) Config.AutoQuest = v end })
ClaimSec:AddToggle({ Title = "Auto Free Wheel Spin", Name = "AutoSpin", Default = false,
    Description = "Uses ChristmasSpin 'spin' whenever your free spin count is above zero.",
    Callback = function(v) Config.AutoSpin = v end })
ClaimSec:AddToggle({ Title = "Auto Claim Event Drops", Name = "AutoDrops", Default = false,
    Description = "Claims nearby AdminLive drops (Cash / Luck / Points boosts).",
    Callback = function(v) Config.AutoDrops = v end })
ClaimSec:AddButton({ Title = "Fly to Next Drop", Name = "FlyDrop", Description = "Tweens to the closest event drop and claims it.",
    Callback = function() teleportToNextDrop() end })

BuySec = UpgradeTab:AddSection({ Title = "Market", Name = "BuySec" })
BuySec:AddToggle({ Title = "Auto Buy Fruit (conveyor)", Name = "AutoBuyFruit", Default = false,
    Description = "Drives conveyor fruit prompts (hold 0.6s) — buys fruit with Cash. Use near the FruitConveyor.",
    Callback = function(v) Config.AutoBuyFruit = v end })

TpSec = TpTab:AddSection({ Title = "Waypoints", Name = "TpSec" })
tpList = {
    { Name = "Own Plot (egg)", Pos = nil },
    { Name = "Lobby Spawn", Pos = Vector3.new(0, 4, 73) },
    { Name = "Giant Tree Arena", Pos = Vector3.new(GIANT_TREE_CENTER.X, 4, GIANT_TREE_CENTER.Z) },
    { Name = "Fruit Conveyor", Pos = nil },
}
task.spawn(function()
    task.wait(4)
    rescanZones()
    for _, z in ipairs(farmZones) do
        table.insert(tpList, { Name = z.Name, Pos = Vector3.new(z.Pos.X, z.Pos.Y + 4, z.Pos.Z) })
    end
end)
tpNames, tpMap = {}, {}
for i, e in ipairs(tpList) do tpNames[i] = e.Name; tpMap[e.Name] = e end
selectedTp = tpNames[1]
if TpSec.AddDropdown then
    TpSec:AddDropdown({ Title = "Select Destination", Name = "SelTp", Options = tpNames, Values = tpNames,
        Default = selectedTp, Description = "Choose a warp destination (zones auto-load).",
        Callback = function(v)
            local key = type(v) == "table" and v[1] or tostring(v)
            selectedTp = key
            if not tpMap[key] then
                for _, e in ipairs(tpList) do if e.Name == key then tpMap[key] = e end end
            end
        end })
end
TpSec:AddButton({ Title = "Teleport Character", Name = "TpBtn", Description = "Warps to the selected destination.",
    Callback = function()
        local entry = tpMap[selectedTp]
        if not entry then return end
        local pos = entry.Pos
        if entry.Name == "Own Plot (egg)" then
            local plot = getOwnPlot()
            local plate = plot and (plot:FindFirstChild("Plate") or plot:FindFirstChildWhichIsA("BasePart"))
            pos = plate and plate.Position or nil
        elseif entry.Name == "Fruit Conveyor" then
            local lobby = L.WS:FindFirstChild("Lobby")
            local conv = lobby and lobby:FindFirstChild("FruitConveyor")
            pos = conv and modelPos(conv) or nil
        end
        if pos then
            safeTeleport(Vector3.new(pos.X, pos.Y + 4, pos.Z), pos.Y + 30)
            notify("Teleports", "Warped to " .. selectedTp, 3)
        else
            notify("Teleports", "Position not found — try Rescan", 3)
        end
    end })

MoveSec = VisualTab:AddSection({ Title = "Character Movement", Name = "CharMove" })
MoveSec:AddToggle({ Title = "TPWalk (speed boost)", Name = "Tpwalk", Default = false,
    Description = "Noclip-translation walk: your character slides in the move direction.",
    Callback = function(v)
        Config.TpwalkEnabled = v
        if v then startTpwalk() else stopTpwalk() end
    end })
if MoveSec.AddInput then
    MoveSec:AddInput({ Title = "TPWalk Speed", Name = "TpwalkSpeed", Default = "1.5", PlaceHolder = "1.5",
        Callback = function(v) local n = tonumber(v); if n and n > 0 then Config.TpwalkSpeed = n end end })
end
MoveSec:AddToggle({ Title = "Noclip", Name = "Noclip", Default = false,
    Description = "Walk through trees, gates and walls.",
    Callback = function(v) Config.NoclipEnabled = v; if not v then restoreCollide() end end })
MoveSec:AddToggle({ Title = "Infinite Jump", Name = "InfJump", Default = false,
    Description = "Jump mid-air forever.",
    Callback = function(v) Config.InfJump = v end })
MoveSec:AddToggle({ Title = "Custom WalkSpeed", Name = "WsToggle", Default = false,
    Description = "Locks WalkSpeed continuously.",
    Callback = function(v)
        Config.WalkSpeedEnabled = v
        local _, hum = getChar()
        if hum then hum.WalkSpeed = v and Config.WalkSpeedValue or 16 end
    end })
MoveSec:AddSlider({ Title = "WalkSpeed", Name = "WsSlider", Min = 16, Max = 250, Increment = 1, Default = 16,
    Description = "Custom walk speed (default 16).",
    Callback = function(v)
        Config.WalkSpeedValue = tonumber(v) or 16
        local _, hum = getChar()
        if hum and Config.WalkSpeedEnabled then hum.WalkSpeed = Config.WalkSpeedValue end
    end })
MoveSec:AddToggle({ Title = "Custom JumpPower", Name = "JpToggle", Default = false,
    Description = "Locks JumpPower continuously.",
    Callback = function(v)
        Config.JumpPowerEnabled = v
        local _, hum = getChar()
        if hum then hum.JumpPower = v and Config.JumpPowerValue or 50 end
    end })
MoveSec:AddSlider({ Title = "JumpPower", Name = "JpSlider", Min = 50, Max = 300, Increment = 5, Default = 50,
    Description = "Custom jump strength (default 50).",
    Callback = function(v)
        Config.JumpPowerValue = tonumber(v) or 50
        local _, hum = getChar()
        if hum and Config.JumpPowerEnabled then hum.JumpPower = Config.JumpPowerValue end
    end })

PerfSec = VisualTab:AddSection({ Title = "Visuals & Performance", Name = "PerfSec" })
PerfSec:AddToggle({ Title = "Fullbright", Name = "Fullbright", Default = false,
    Description = "Max lighting, no shadows/fog.",
    Callback = function(v)
        Config.Fullbright = v
        if v then
            L.Light.Ambient = Color3.fromRGB(255,255,255)
            L.Light.OutdoorAmbient = Color3.fromRGB(255,255,255)
            L.Light.Brightness = 2
            L.Light.FogEnd = 100000
        else
            L.Light.Ambient = Color3.fromRGB(128,128,128)
            L.Light.OutdoorAmbient = Color3.fromRGB(128,128,128)
            L.Light.Brightness = 1
            L.Light.FogEnd = 1000
        end
    end })
disabledEffects = {}
PerfSec:AddToggle({ Title = "Reduce Lag / FPS Booster", Name = "ReduceLag", Default = false,
    Description = "Disables particles, beams, trails and shadows.",
    Callback = function(v)
        Config.ReduceLag = v
        if v then
            L.Light.GlobalShadows = false
            for _, obj in ipairs(L.WS:GetDescendants()) do
                if (obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles")) and obj.Enabled then
                    obj.Enabled = false
                    table.insert(disabledEffects, obj)
                end
            end
            notify("Performance", "Heavy particles disabled.", 3)
        else
            L.Light.GlobalShadows = true
            for _, obj in ipairs(disabledEffects) do
                if obj and obj.Parent then obj.Enabled = true end
            end
            table.clear(disabledEffects)
            notify("Performance", "Effects restored.", 2)
        end
    end })

HookSec = HookTab:AddSection({ Title = "Webhook Settings", Name = "HookSec" })
if HookSec.AddInput then
    HookSec:AddInput({ Title = "Webhook URL", Name = "HookURL", Default = "", PlaceHolder = "https://discord.com/api/webhooks/...",
        Callback = function(v) Config.WebhookURL = v end })
end
HookSec:AddToggle({ Title = "Auto Send Webhook", Name = "AutoHook", Default = false,
    Description = "Sends a PinatHub status embed every 10 seconds.",
    Callback = function(v) Config.AutoWebhook = v end })
HookSec:AddButton({ Title = "Test Webhook", Name = "TestHook", Description = "Sends a test embed.",
    Callback = function() sendWebhook(true) end })

CfgSec = SettingsTab:AddSection({ Title = "Config Manager", Name = "CfgMgr" })
configPrefix = "PinatHub_CTEG_"
if CfgSec.AddInput then
    CfgSec:AddInput({ Title = "Config Name", Name = "CfgName", Default = "default", PlaceHolder = "Config name...",
        Callback = function(v) _G.__PinatCfgName = (type(v) == "string" and v:gsub("[^%w_%-]", "")) or "default" end })
end
CfgSec:AddButton({ Title = "Save Config", Name = "SaveCfg", Description = "Saves settings to disk.",
    Callback = function()
        if typeof(writefile) ~= "function" then notify("Config", "Executor lacks writefile", 3) return end
        local name = _G.__PinatCfgName or "default"
        local data = {}
        for k, v in pairs(Config) do
            if type(v) ~= "Instance" then data[k] = v end
        end
        pcall(writefile, configPrefix .. name .. ".json", L.Http:JSONEncode(data))
        notify("Config", "Saved: " .. name, 3)
    end })
CfgSec:AddButton({ Title = "Load Config", Name = "LoadCfg", Description = "Loads the saved config.",
    Callback = function()
        local name = _G.__PinatCfgName or "default"
        local path = configPrefix .. name .. ".json"
        if typeof(readfile) == "function" and typeof(isfile) == "function" and isfile(path) then
            local ok, raw = pcall(readfile, path)
            if ok and raw then
                local pok, decoded = pcall(function() return L.Http:JSONDecode(raw) end)
                if pok and type(decoded) == "table" then
                    for k, v in pairs(decoded) do
                        if type(Config[k]) == type(v) then Config[k] = v end
                    end
                    notify("Config", "Loaded: " .. name, 3)
                end
            end
        else
            notify("Config", "File not found: " .. path, 3)
        end
    end })

HubSec = SettingsTab:AddSection({ Title = "Hub Controls", Name = "HubCtrl" })
HubSec:AddButton({ Title = "Join Official Discord", Name = "JoinDC",
    Description = "Copies the PinatHub Discord invite.",
    Callback = function()
        local copied = false
        if typeof(setclipboard) == "function" then
            pcall(setclipboard, "https://discord.gg/YGMyhWwThY"); copied = true
        elseif typeof(toclipboard) == "function" then
            pcall(toclipboard, "https://discord.gg/YGMyhWwThY"); copied = true
        end
        notify("Discord", copied and "discord.gg/YGMyhWwThY copied to clipboard!" or "Discord: discord.gg/YGMyhWwThY", 4)
    end })
HubSec:AddButton({ Title = "Server Hop", Name = "ServerHop", Description = "In-game AfkHop request, then direct teleport fallback.",
    Callback = function() serverHop() end })
HubSec:AddButton({ Title = "Unload Hub", Name = "Unload", Description = "Stops everything and removes the UI.",
    Callback = function()
        if getgenv().__PinatHub_CTEG_Cleanup then getgenv().__PinatHub_CTEG_Cleanup() end
    end })

webhookTimer = 0
isRunning = true
table.insert(cleanupTasks, function()
    isRunning = false
    Config.AutoChop, Config.AutoPick, Config.AutoFeed, Config.AutoHatch = false, false, false, false
    Config.AutoBat, Config.AutoAxe, Config.AutoQuest, Config.AutoSpin = false, false, false, false
    Config.AutoDrops, Config.AutoBuyFruit = false, false
    Config.AutoTrain, Config.AutoTrainUpg, Config.AutoSwingNative = false, false, false
    pcall(function() L.P:SetAttribute("AutoSwing", nil) end)
    stopTpwalk()
    Config.NoclipEnabled = false
end)

task.spawn(function()
    while isRunning do
        task.wait(0.5)
        pcall(function()
            local elapsed = os.time() - startTime
            local cash = getCash()
            if startCash == nil then startCash = cash end
            local earned = cash - (startCash or cash)
            setPara(pElapsed, "Elapsed Time", fmtTime(elapsed))
            setPara(pCash, "Cash", "$ " .. fmtInt(cash))
            setPara(pEarned, "Session Earned", "$ " .. fmtInt(earned))
            setPara(pPoints, "TimePoints", fmtInt(getAttr("TimePoints")) .. "  (Chocolate: " .. fmtInt(getAttr("Chocolate")) .. ")")
            local lvl = math.floor(getAttr("AxeLevel")) + 1
            local def = AXES[math.clamp(lvl, 1, #AXES)]
            setPara(pAxe, "Axe / Force", (def and def.Name or "Axe " .. lvl) .. "  |  Force: " .. fmtInt(getAttr("Force")))
            setPara(pCarry, "Carrying", tostring(L.P:GetAttribute("CarriedFruit") or "none"))
            setPara(pPingFps, "Ping / FPS", getPing() .. " ms  /  " .. lastFPS)
            setPara(pStatus, "Farm Status", vStatus.Text)
        end)
        if Config.AutoWebhook and (Config.WebhookURL or "") ~= "" then
            webhookTimer = webhookTimer + 0.5
            if webhookTimer >= 10 then
                webhookTimer = 0
                sendWebhook(false)
            end
        end
    end
end)

pcall(function()
    for _, v in pairs(getconnections(L.P.Idled)) do
        v:Disable()
    end
end)

_origNearest = nearestStandingTree
nearestStandingTree = function(fromPos, maxDist, zoneName)
    if not zoneName then return _origNearest(fromPos, maxDist, nil) end
    local zoneModel
    for _, z in ipairs(farmZones) do
        if z.Name == zoneName then zoneModel = z.Model break end
    end
    local best, bestD = nil, maxDist or math.huge
    for _, e in ipairs(getStandingTrees()) do
        local inZone = (not zoneModel) or e.Model:IsDescendantOf(zoneModel)
        if inZone then
            local d = (e.Pos - fromPos).Magnitude
            if d < bestD then best, bestD = e, d end
        end
    end
    if not best then return _origNearest(fromPos, maxDist, nil) end
    return best, bestD
end

L.P.CharacterAdded:Connect(function(char)
    task.wait(1)
    pcall(function()
        if Config.TpwalkEnabled then stopTpwalk(); startTpwalk() end
        if Config.WalkSpeedEnabled then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = Config.WalkSpeedValue end
        end
    end)
end)

task.spawn(function()
    while isRunning do
        task.wait(60)
        pcall(rescanZones)
    end
end)

PredTab = Window:AddTab({ Title = "Predictor", Icon = "zap", Color = "Sunset", Description = "Egg odds calculator (PetOdds math)." })
StatsTab2 = Window:AddTab({ Title = "Game Stats", Icon = "activity", Color = "Emerald", Description = "Live game data + hatch tracker." })

pcall(function()
    FlySec:AddToggle({ Title = "Turbo Chop", Name = "TurboMode", Default = false,
        Description = "0.36s chop interval + sticky tree target + cached axe (faster farming).",
        Callback = function(v) Config.TurboMode = v end })
end)
pcall(function()
    FlySec:AddToggle({ Title = "Smart Feed (best fruit first)", Name = "SmartFeed", Default = false,
        Description = "Auto pickup prefers the highest-XP fruit in range so the egg grows fastest.",
        Callback = function(v) Config.SmartFeed = v end })
end)
pcall(function()
    FlySec:AddToggle({ Title = "Smart Farm (power check)", Name = "SmartFarm", Default = true,
        Description = "Only chops trees your Force can handle. Skips zones that are too strong and moves to the best zone you can farm.",
        Callback = function(v) Config.SmartFarm = v end })
end)
pcall(function()
    local TrainSec = FarmTab:AddSection({ Title = "Auto Training (💪 Force)", Name = "AutoTrainSec" })
    TrainSec:AddToggle({ Title = "Auto Training", Name = "AutoTrain", Default = false,
        Description = "Chops your TrainingLog every 0.38s. This is the only way to raise Force. Turning OFF releases chop/pick immediately.",
        Callback = function(v)
            Config.AutoTrain = v
            if not v then trainActive = false end
        end })
    TrainSec:AddToggle({ Title = "Auto Upgrade Training", Name = "AutoTrainUpg", Default = false,
        Description = "Buys the next training level from the sign when you have enough cash.",
        Callback = function(v) Config.AutoTrainUpg = v end })
    TrainSec:AddToggle({ Title = "Native AutoSwing (anti-cheat friendly)", Name = "AutoSwingNative", Default = false,
        Description = "Sets the game's own AutoSwing attribute. The game swings for you every 0.38s.",
        Callback = function(v)
            Config.AutoSwingNative = v
            pcall(function() L.P:SetAttribute("AutoSwing", v or nil) end)
        end })
end)
pcall(function()
    CombatSec:AddToggle({ Title = "Multi-Target Bat", Name = "MultiBat", Default = true,
        Description = "One swing claims BatHit on EVERY player within Range+Leeway (server dedupes per player).",
        Callback = function(v) Config.MultiBat = v end })
end)
pcall(function()
    CombatSec:AddToggle({ Title = "Titan Auto Fight", Name = "TitanFight", Default = false,
        Description = "Watches GiantEgg Phase Titan/Boost — keeps you inside reach 24 and swings every second.",
        Callback = function(v) Config.TitanFight = v end })
end)
pcall(function()
    ClaimSec:AddToggle({ Title = "Auto Upgrade Garden", Name = "AutoGarden", Default = false,
        Description = "Unlocks/upgrades your Watering Can (speed) + Fertilizer (luck) with TimePoints.",
        Callback = function(v) Config.AutoGarden = v end })
end)
pcall(function()
    ClaimSec:AddToggle({ Title = "Auto Buy Christmas Shop", Name = "AutoXmasShop", Default = false,
        Description = "Spends Chocolate: Reindeer mount (250) > Base skin (150) > Candy Cane Axe (100).",
        Callback = function(v) Config.AutoXmasShop = v end })
end)
pcall(function()
    BuySec:AddToggle({ Title = "Auto Buy Mount (shop rotation)", Name = "AutoMount", Default = false,
        Description = "Buys the strongest shop mount you can afford + auto-equips your best owned mount.",
        Callback = function(v) Config.AutoMount = v end })
end)
pcall(function()
    BuySec:AddToggle({ Title = "Auto Open Moon Egg", Name = "AutoMoonEgg", Default = false,
        Description = "Fires MoonEgg 'open' when your moon egg timer is done (flies to it if far).",
        Callback = function(v) Config.AutoMoonEgg = v end })
end)
pcall(function()
    CfgSec:AddButton({ Title = "UI Scale +", Name = "UIScaleUp", Description = "Bigger UI and text.",
        Callback = function()
            if UI_scaleObj then
                UI_scaleObj.Scale = math.clamp(UI_scaleObj.Scale + 0.05, 0.8, 1.8)
                Config.UIScaleValue = UI_scaleObj.Scale
                notify("UI Scale", ("%.2fx"):format(UI_scaleObj.Scale), 2)
            end
        end })
    CfgSec:AddButton({ Title = "UI Scale −", Name = "UIScaleDown", Description = "Smaller UI and text.",
        Callback = function()
            if UI_scaleObj then
                UI_scaleObj.Scale = math.clamp(UI_scaleObj.Scale - 0.05, 0.8, 1.8)
                Config.UIScaleValue = UI_scaleObj.Scale
                notify("UI Scale", ("%.2fx"):format(UI_scaleObj.Scale), 2)
            end
        end })
end)

PredSec = PredTab:AddSection({ Title = "Egg Odds", Name = "PredSec" })
predEggNames = {}
for _, e in ipairs(EGGS) do table.insert(predEggNames, e.Name) end
predSelected = predEggNames[1]
predLuck = 1
overlayFrame = nil
pPredOut = PredSec:AddParagraph({ Title = "Odds", Content = "Select an egg..." })

local function predEggKeyByName(name)
    for _, e in ipairs(EGGS) do if e.Name == name then return e.Key end end
    return nil
end

if PredSec.AddDropdown then
    PredSec:AddDropdown({ Title = "Select Egg", Name = "PredEgg", Options = predEggNames, Values = predEggNames,
        Default = predSelected, Description = "All 28 zone eggs + Primal + Christmas (odds from PetOdds).",
        Callback = function(v)
            predSelected = type(v) == "table" and v[1] or tostring(v)
            local key = predEggKeyByName(predSelected)
            setPara(pPredOut, "Odds — " .. predSelected, key and predictorSummary(key, predLuck) or "Unknown egg")
        end })
end
if PredSec.AddInput then
    PredSec:AddInput({ Title = "Luck Multiplier (mutations)", Name = "PredLuck", Default = "1", PlaceHolder = "1 / 2 / 2.5 ...",
        Callback = function(v) local n = tonumber(v); if n and n >= 1 then predLuck = n end end })
end

PredSec:AddButton({ Title = "Show Odds", Name = "PredShow", Description = "Calculates tier/species/mutation/giant odds.",
    Callback = function()
        local key = predEggKeyByName(predSelected)
        setPara(pPredOut, "Odds — " .. predSelected, key and predictorSummary(key, predLuck) or "Unknown egg")
    end })
PredSec:AddButton({ Title = "Predict Nearest Egg", Name = "PredNear", Description = "Reads the EggId of the egg closest to you and shows its odds.",
    Callback = function()
        local _, _, hrp = getChar()
        if not hrp then return end
        local plots = L.WS:FindFirstChild("Plots")
        if not plots then return end
        local best, bestD = nil, math.huge
        for _, plot in ipairs(plots:GetChildren()) do
            local eggs = plot:FindFirstChild("Eggs")
            if eggs then
                for _, egg in ipairs(eggs:GetChildren()) do
                    local pos = modelPos(egg)
                    if pos then
                        local d = (pos - hrp.Position).Magnitude
                        if d < bestD then best, bestD = egg, d end
                    end
                end
            end
        end
        if best then
            local id = tostring(best:GetAttribute("EggId") or best:GetAttribute("Tier") or "")
            local egg = eggByKey(id) or eggByKey(best.Name:gsub(" Egg$", ""))
            if egg then
                predSelected = egg.Name
                setPara(pPredOut, "Odds — " .. egg.Name, predictorSummary(egg.Key, predLuck))
                notify("Predictor", "Nearest egg: " .. egg.Name, 3)
            else
                notify("Predictor", "Unknown egg id: " .. id, 3)
            end
        else
            notify("Predictor", "No eggs found nearby", 3)
        end
    end })
PredSec:AddButton({ Title = "Simulate Roll", Name = "PredRoll", Description = "Random roll replica: tier + species + mutations + giant.",
    Callback = function()
        local key = predEggKeyByName(predSelected)
        if key then
            local res = simulateRoll(key)
            setPara(pPredOut, "Roll Simulator — " .. predSelected, res)
        end
    end })

GS1 = StatsTab2:AddSection({ Title = "Your Progress", Name = "GSProgress" })
pEggs = GS1:AddParagraph({ Title = "Egg Growth", Content = "Loading..." })
pQuests = GS1:AddParagraph({ Title = "Quests", Content = "Loading..." })
pGarden = GS1:AddParagraph({ Title = "Mutation Garden", Content = "Loading..." })
pXPHook = GS1:AddParagraph({ Title = "Passive Egg XP", Content = "0 XP/s" })

GS2 = StatsTab2:AddSection({ Title = "Server & Records", Name = "GSServer" })
pBoard = GS2:AddParagraph({ Title = "Leaderboards", Content = "Loading..." })
pHatchLog = GS2:AddParagraph({ Title = "Hatch Tracker (your hatches)", Content = "No hatches yet..." })

GS2:AddButton({ Title = "Toggle Stats Overlay", Name = "ToggleOverlay", Description = "Small draggable gray-neon stats panel on screen.",
    Callback = function()
        Config.StatsOverlay = not Config.StatsOverlay
        if overlayFrame then overlayFrame.Visible = Config.StatsOverlay end
        notify("Stats", Config.StatsOverlay and "Overlay ON" or "Overlay OFF", 2)
    end })

overlayLabels = {}
do
    local okCore, CoreGui = pcall(function() return game:GetService("CoreGui") end)
    local parentGui
    if type(gethui) == "function" then
        local okH, h = pcall(gethui)
        parentGui = okH and h or nil
    end
    if not parentGui and okCore then parentGui = CoreGui end
    if not parentGui then parentGui = L.P:WaitForChild("PlayerGui") end
    local old = parentGui:FindFirstChild("PinatStatsOverlay")
    if old then old:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "PinatStatsOverlay"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 2147483646
    gui.Parent = parentGui
    local OVERLAY_W, TITLE_H, ROW_H = 250, 34, 24
    local frame = Instance.new("Frame")
    frame.Name = "Main"
    frame.Size = UDim2.fromOffset(OVERLAY_W, TITLE_H + 8)
    frame.Position = UDim2.fromOffset(12, 200)
    frame.BackgroundColor3 = NEON.bg
    frame.BackgroundTransparency = 0.10
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = NEON.stroke; stroke.Thickness = 1.4; stroke.Transparency = 0.25
    local title = Instance.new("Frame")
    title.Name = "TitleBar"
    title.Size = UDim2.new(1, 0, 0, TITLE_H)
    title.BackgroundColor3 = NEON.panel
    title.BorderSizePixel = 0
    title.Parent = frame
    Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)
    local tLogo = Instance.new("ImageLabel")
    tLogo.Name = "Logo"
    tLogo.Size = UDim2.fromOffset(22, 22)
    tLogo.Position = UDim2.fromOffset(7, (TITLE_H - 22) / 2)
    tLogo.BackgroundTransparency = 1
    tLogo.Image = PINAT_LOGO_ID
    tLogo.ScaleType = Enum.ScaleType.Fit
    tLogo.Parent = title
    local tText = Instance.new("TextLabel")
    tText.Name = "TitleText"
    tText.Size = UDim2.new(1, -40, 1, 0)
    tText.Position = UDim2.fromOffset(36, 0)
    tText.BackgroundTransparency = 1
    tText.Text = "PinatHub Stats"
    tText.TextColor3 = NEON.text
    tText.Font = Enum.Font.GothamBold
    tText.TextSize = 16
    tText.TextXAlignment = Enum.TextXAlignment.Left
    tText.Parent = title
    local list = Instance.new("Frame")
    list.Name = "List"
    list.Position = UDim2.fromOffset(0, TITLE_H)
    list.Size = UDim2.new(1, 0, 0, 0)
    list.BackgroundTransparency = 1
    list.Parent = frame
    local layout = Instance.new("UIListLayout", list)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 2)
    local pad = Instance.new("UIPadding", list)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 6)
    local rows = { "Cash", "TimePoints", "Axe / Force", "Zone Check", "Carrying", "Egg Growth", "Passive XP", "Ping / FPS" }
    for i, labelName in ipairs(rows) do
        local row = Instance.new("TextLabel")
        row.Name = labelName
        row.Size = UDim2.new(1, -20, 0, ROW_H)
        row.Position = UDim2.fromOffset(10, 0)
        row.BackgroundTransparency = 1
        row.Text = labelName .. ":  -"
        row.TextColor3 = NEON.text
        row.Font = Enum.Font.GothamMedium
        row.TextSize = 15
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextTruncate = Enum.TextTruncate.AtEnd
        row.LayoutOrder = i
        row.Parent = list
        overlayLabels[labelName] = row
    end
    task.spawn(function()
        while gui.Parent do
            task.wait(0.5)
            local h = TITLE_H + #rows * (ROW_H + 2) + 10
            frame.Size = UDim2.fromOffset(OVERLAY_W, h)
        end
    end)
    do
        local dragging, dragStart, startPos = false, nil, nil
        title.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end)
        L.UIS.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
        L.UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end
    overlayFrame = frame
    table.insert(cleanupTasks, function() gui:Destroy() end)
end

task.spawn(function()
    while isRunning do
        task.wait(0.25)
        local ok, err = pcall(function()
            if Config.AutoGarden then gardenStep() end
            if Config.AutoXmasShop then xmasShopStep() end
            if Config.AutoMount then mountStep() end
            if Config.AutoMoonEgg then moonEggStep() end
            titanFightStep()
        end)
        if not ok then dbg("v2 loop error:", err) end
    end
end)

task.spawn(function()
    while isRunning do
        task.wait(1)
        pcall(function()
            setPara(pEggs, "Egg Growth", ownEggsText())
            setPara(pQuests, "Quests", questsText())
            setPara(pGarden, "Mutation Garden", gardenText())
            local xps = passiveXPPerSec()
            setPara(pXPHook, "Passive Egg XP", string.format("%.1f XP/s (%s total since load)", xps, fmtInt(passiveXP)))
            setPara(pBoard, "Leaderboards", leaderboardText())
            setPara(pHatchLog, "Hatch Tracker", #hatchLog > 0 and table.concat(hatchLog, "\n") or "No hatches yet...")
            if overlayFrame and Config.StatsOverlay then
                local eggs = getOwnEggsInfo()
                local eggLine = "-"
                for _, e in ipairs(eggs) do
                    eggLine = e.Ready and "READY!" or (math.floor(e.Pct * 100) .. "%")
                    break
                end
                local axeLvl = math.floor(getAttr("AxeLevel")) + 1
                local def = AXES[math.clamp(axeLvl, 1, #AXES)]
                local force = getAttr("Force")
                local bz = bestZoneForForce(force)
                local lbl = overlayLabels
                if lbl["Cash"] then lbl["Cash"].Text = "Cash: $ " .. fmtInt(getCash()) end
                if lbl["TimePoints"] then lbl["TimePoints"].Text = "TimePoints: " .. fmtInt(getAttr("TimePoints")) end
                if lbl["Axe / Force"] then lbl["Axe / Force"].Text = "Axe: " .. (def and def.Name or axeLvl) .. " | 💪 " .. fmtInt(force) end
                if lbl["Zone Check"] then lbl["Zone Check"].Text = ("Zone: %s (💪%s) %s"):format(
                    ZONE_NAMES[bz] or tostring(bz), fmtInt(zoneRecommended(bz)),
                    force >= zoneRecommended(bz) and "OK" or "TOO STRONG") end
                if lbl["Carrying"] then lbl["Carrying"].Text = "Carrying: " .. tostring(L.P:GetAttribute("CarriedFruit") or "none") end
                if lbl["Egg Growth"] then lbl["Egg Growth"].Text = "Egg: " .. eggLine end
                if lbl["Passive XP"] then lbl["Passive XP"].Text = string.format("XP: %.1f/s", passiveXPPerSec()) end
                if lbl["Ping / FPS"] then lbl["Ping / FPS"].Text = getPing() .. " ms / " .. lastFPS .. " FPS" end
            end
        end)
    end
end)

notify("PinatHub", "Loaded. All features ready.", 5)
print("[PinatHub] Loaded. Auto farm wired to EggGame remotes.")
