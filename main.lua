--[[
   - OPEN SOURCE
   - BY Nazuna Nanakusa Scripts
   - Feel free to use it!
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")

local player = Players.LocalPlayer

-- ============================================================
-- VERIFICACIÓN DE JUEGO (SOLO POR PLACE ID)
-- ============================================================
local ALLOWED_PLACE_ID = 118973301158777

if game.PlaceId ~= ALLOWED_PLACE_ID then
    pcall(function()
        game:GetService("Players").LocalPlayer:Kick("Este script no es perteneciente al juego correcto!")
    end)
    return
end

-- ============================================================
-- CONFIGURACIÓN
-- ============================================================
local CONFIG = {
    REMOTE_PATH = "Assets.Remotes.AddTrophy",
    REMOTE_NAME = "AddTrophy",
    FARM_FIRES_PER_FRAME = 200,
    FARM_PAYLOAD = { 999999 },

    -- Imagen del UI principal
    BG_IMAGE_ID = "rbxassetid://117154391152025",

    -- Imagen y texto de la intro
    INTRO_IMAGE_ID = "rbxassetid://76750421257271",
    INTRO_TEXT = "Nazuna Scripts",
    INTRO_ICON_SIZE = 150,

    PANEL_WIDTH  = 576,
    PANEL_HEIGHT = 324,
    TITLE_HEIGHT = 36,

    TP_POSITION = Vector3.new(-82.4072647, 12290.8193, 93.5466537),
    TP_ROTATION = {
        -0.999847353, -1.1420821e-09, 0.017472297,
         7.67383157e-10, 1, 1.09278595e-07,
         0.017472297, 0, -0.999847353,
    },

    DEFAULT_SPEED = 16,
    DEFAULT_JUMP  = 50,
}

-- ============================================================
-- CFrame TP
-- ============================================================
local function buildTPCFrame()
    local p = CONFIG.TP_POSITION
    local r = CONFIG.TP_ROTATION
    return CFrame.new(
        p.X, p.Y, p.Z,
        r[1], r[2], r[3],
        r[4], r[5], r[6],
        r[7], r[8], r[9]
    )
end
local TP_CFRAME = buildTPCFrame()

-- ============================================================
-- ESTADO
-- ============================================================
local STATE = {
    speedEnabled = false,
    speedValue   = CONFIG.DEFAULT_SPEED,
    jumpEnabled  = false,
    jumpValue    = CONFIG.DEFAULT_JUMP,
    farmEnabled  = false,
    farmSent     = 0,
    remote       = nil,
    gui          = nil,
    introDone    = false,
}

-- ============================================================
-- REMOTE
-- ============================================================
local function getRemote()
    if STATE.remote and STATE.remote.Parent then return STATE.remote end

    local cur = ReplicatedStorage
    for part in string.gmatch(CONFIG.REMOTE_PATH, "[^%.]+") do
        cur = cur and cur:FindFirstChild(part)
    end
    if cur and cur:IsA("RemoteEvent") then
        STATE.remote = cur
        return cur
    end

    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") and d.Name == CONFIG.REMOTE_NAME then
            STATE.remote = d
            return d
        end
    end
    return nil
end

-- ============================================================
-- UTILIDADES DE BOTONES
-- ============================================================
local COLOR_ON_BG    = Color3.fromRGB(160, 235, 190)
local COLOR_ON_TEXT  = Color3.fromRGB(12, 28, 18)
local COLOR_OFF_BG   = Color3.fromRGB(200, 205, 220)
local COLOR_OFF_TEXT = Color3.fromRGB(15, 15, 20)

local function setToggleVisual(btn, enabled)
    if enabled then
        btn.BackgroundColor3 = COLOR_ON_BG
        btn.TextColor3 = COLOR_ON_TEXT
        btn.Text = "ON"
    else
        btn.BackgroundColor3 = COLOR_OFF_BG
        btn.TextColor3 = COLOR_OFF_TEXT
        btn.Text = "Apply"
    end
end

-- ============================================================
-- INTRO ANIMADA
-- ============================================================
local function playIntro()
    local pg = player:WaitForChild("PlayerGui", 10)
    if not pg then return end

    local old = pg:FindFirstChild("NazunaIntro")
    if old then old:Destroy() end

    local intro = Instance.new("ScreenGui")
    intro.Name = "NazunaIntro"
    intro.ResetOnSpawn = false
    intro.IgnoreGuiInset = true
    intro.DisplayOrder = 100
    intro.Parent = pg

    -- Fondo oscuro temporal para que se vea limpio el intro
    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 1
    backdrop.BorderSizePixel = 0
    backdrop.Parent = intro

    -- Imagen (icono) que crece desde el centro
    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)
    icon.Size = UDim2.new(0, 0, 0, 0)
    icon.BackgroundTransparency = 1
    icon.Image = CONFIG.INTRO_IMAGE_ID
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Parent = intro

    -- Texto que aparecerá al lado mientras se mueve
    local textLabel = Instance.new("TextLabel")
    textLabel.Name = "TitleText"
    textLabel.AnchorPoint = Vector2.new(0, 0.5)
    textLabel.Position = UDim2.new(0.5, 95, 0.5, 0)
    textLabel.Size = UDim2.new(0, 280, 0, 50)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = ""
    textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    textLabel.TextStrokeTransparency = 0.5
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextSize = 34
    textLabel.TextXAlignment = Enum.TextXAlignment.Left
    textLabel.TextTransparency = 1
    textLabel.Parent = intro

    -- 1) Crecer lentamente desde el centro
    local growInfo = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(icon, growInfo, {
        Size = UDim2.new(0, CONFIG.INTRO_ICON_SIZE, 0, CONFIG.INTRO_ICON_SIZE)
    }):Play()

    task.wait(1.0)

    -- 2) Mover a la izquierda
    local moveInfo = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(icon, moveInfo, {
        Position = UDim2.new(0.5, -230, 0.5, 0)
    }):Play()

    -- El texto se posiciona a la derecha del icono final y empieza a aparecer
    textLabel.Position = UDim2.new(0.5, -150, 0.5, 0)
    TweenService:Create(textLabel, TweenInfo.new(0.3), {
        TextTransparency = 0
    }):Play()

    -- 3) Efecto máquina de escribir mientras se mueve
    local fullText = CONFIG.INTRO_TEXT
    local shown = ""
    for i = 1, #fullText do
        shown = fullText:sub(1, i)
        textLabel.Text = shown
        task.wait(0.055)
    end

    task.wait(0.5)

    -- 4) Desvanecer intro
    local fadeInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    TweenService:Create(icon, fadeInfo, { ImageTransparency = 1 }):Play()
    TweenService:Create(textLabel, fadeInfo, { TextTransparency = 1 }):Play()

    task.wait(0.4)
    intro:Destroy()
    STATE.introDone = true
end

-- ============================================================
-- CREAR GUI PRINCIPAL
-- ============================================================
local function createGUI()
    local pg = player:WaitForChild("PlayerGui", 10)
    if not pg then return nil end

    local old = pg:FindFirstChild("NazunaGUI")
    if old then old:Destroy() end

    local screen = Instance.new("ScreenGui")
    screen.Name = "NazunaGUI"
    screen.ResetOnSpawn = false
    screen.IgnoreGuiInset = true
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.Parent = pg

    local main = Instance.new("Frame")
    main.Name = "MainFrame"
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = UDim2.new(0, CONFIG.PANEL_WIDTH, 0, CONFIG.PANEL_HEIGHT)
    main.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
    main.BorderSizePixel = 0
    main.Active = true
    main.ClipsDescendants = true
    main.Parent = screen

    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = CONFIG.PANEL_WIDTH / CONFIG.PANEL_HEIGHT
    aspect.AspectType = Enum.AspectType.FitWithinMaxSize
    aspect.DominantAxis = Enum.DominantAxis.Width
    aspect.Parent = main

    local mainCorner = Instance.new("UICorner"); mainCorner.CornerRadius = UDim.new(0, 10); mainCorner.Parent = main
    local mainStroke = Instance.new("UIStroke"); mainStroke.Color = Color3.fromRGB(225, 230, 240); mainStroke.Thickness = 1.5; mainStroke.Parent = main

    -- Imagen de fondo
    local bgImage = Instance.new("ImageLabel")
    bgImage.Name = "BackgroundImage"
    bgImage.Size = UDim2.new(1, 0, 1, 0)
    bgImage.BackgroundTransparency = 1
    bgImage.Image = CONFIG.BG_IMAGE_ID
    bgImage.ScaleType = Enum.ScaleType.Crop
    bgImage.ZIndex = 0
    bgImage.Parent = main

    -- Sombra superior
    local topGradient = Instance.new("Frame")
    topGradient.Size = UDim2.new(1, 0, 0, 60)
    topGradient.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    topGradient.BackgroundTransparency = 0.45
    topGradient.BorderSizePixel = 0
    topGradient.ZIndex = 1
    topGradient.Parent = main

    -- Barra de título
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, CONFIG.TITLE_HEIGHT)
    titleBar.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
    titleBar.BackgroundTransparency = 0.25
    titleBar.BorderSizePixel = 0
    titleBar.Active = true
    titleBar.ZIndex = 3
    titleBar.Parent = main

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, -50, 1, 0)
    titleLabel.Position = UDim2.new(0, 14, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Nazuna Nakakusa Script"
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextStrokeTransparency = 0.4
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 16
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.ZIndex = 4
    titleLabel.Parent = titleBar

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 26, 0, 26)
    minBtn.Position = UDim2.new(1, -32, 0.5, -13)
    minBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    minBtn.BackgroundTransparency = 0.15
    minBtn.Text = "—"
    minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.ZIndex = 4
    minBtn.Parent = titleBar
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 6); mc.Parent = minBtn

    -- Panel central
    local controls = Instance.new("Frame")
    controls.Name = "ControlsPanel"
    controls.AnchorPoint = Vector2.new(0.5, 1)
    controls.Position = UDim2.new(0.5, 0, 1, -6)
    controls.Size = UDim2.new(0, 420, 0, 188)
    controls.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    controls.BackgroundTransparency = 0.30
    controls.BorderSizePixel = 0
    controls.ZIndex = 2
    controls.Parent = main
    local cpc = Instance.new("UICorner"); cpc.CornerRadius = UDim.new(0, 10); cpc.Parent = controls
    local cps = Instance.new("UIStroke"); cps.Color = Color3.fromRGB(220, 225, 235); cps.Thickness = 1; cps.Transparency = 0.5; cps.Parent = controls

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -10)
    scroll.Position = UDim2.new(0, 5, 0, 5)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 2
    scroll.ScrollBarImageColor3 = Color3.fromRGB(220, 220, 230)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 3
    scroll.Parent = controls

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = scroll

    -- Fila 2 columnas
    local rowFrame = Instance.new("Frame")
    rowFrame.Size = UDim2.new(1, 0, 0, 66)
    rowFrame.BackgroundTransparency = 1
    rowFrame.LayoutOrder = 1
    rowFrame.ZIndex = 3
    rowFrame.Parent = scroll

    local rowLayout = Instance.new("UIListLayout")
    rowLayout.FillDirection = Enum.FillDirection.Horizontal
    rowLayout.Padding = UDim.new(0, 8)
    rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    rowLayout.Parent = rowFrame

    local function makeColumn(title, defaultVal)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(0, 190, 1, 0)
        card.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
        card.BackgroundTransparency = 0.2
        card.BorderSizePixel = 0
        card.ZIndex = 3
        card.Parent = rowFrame
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = card
        local cs = Instance.new("UIStroke"); cs.Color = Color3.fromRGB(180, 190, 210); cs.Thickness = 1; cs.Transparency = 0.6; cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -12, 0, 18)
        lbl.Position = UDim2.new(0, 8, 0, 5)
        lbl.BackgroundTransparency = 1
        lbl.Text = title
        lbl.TextColor3 = Color3.fromRGB(235, 235, 245)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 4
        lbl.Parent = card

        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0, 82, 0, 28)
        box.Position = UDim2.new(0, 8, 0, 28)
        box.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.Text = tostring(defaultVal)
        box.Font = Enum.Font.Code
        box.TextSize = 13
        box.ClearTextOnFocus = false
        box.ZIndex = 4
        box.Parent = card
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 5); bc.Parent = box

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 84, 0, 28)
        btn.Position = UDim2.new(1, -92, 0, 28)
        btn.BackgroundColor3 = COLOR_OFF_BG
        btn.TextColor3 = COLOR_OFF_TEXT
        btn.Text = "Apply"
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.ZIndex = 4
        btn.Parent = card
        local btc = Instance.new("UICorner"); btc.CornerRadius = UDim.new(0, 5); btc.Parent = btn

        return card, box, btn
    end

    local speedCard, speedBox, speedApply = makeColumn("Velocidad", CONFIG.DEFAULT_SPEED)
    local jumpCard,  jumpBox,  jumpApply  = makeColumn("PowerJump", CONFIG.DEFAULT_JUMP)

    -- Farm Trophy
    local farmCard = Instance.new("Frame")
    farmCard.Size = UDim2.new(1, -10, 0, 48)
    farmCard.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    farmCard.BackgroundTransparency = 0.2
    farmCard.BorderSizePixel = 0
    farmCard.LayoutOrder = 2
    farmCard.ZIndex = 3
    farmCard.Parent = scroll
    local fcC = Instance.new("UICorner"); fcC.CornerRadius = UDim.new(0, 8); fcC.Parent = farmCard
    local fcS = Instance.new("UIStroke"); fcS.Color = Color3.fromRGB(180, 190, 210); fcS.Thickness = 1; fcS.Transparency = 0.6; fcS.Parent = farmCard

    local farmTitle = Instance.new("TextLabel")
    farmTitle.Size = UDim2.new(0, 120, 1, 0)
    farmTitle.Position = UDim2.new(0, 12, 0, 0)
    farmTitle.BackgroundTransparency = 1
    farmTitle.Text = "Farm Trophy"
    farmTitle.TextColor3 = Color3.fromRGB(235, 235, 245)
    farmTitle.Font = Enum.Font.GothamBold
    farmTitle.TextSize = 12
    farmTitle.TextXAlignment = Enum.TextXAlignment.Left
    farmTitle.ZIndex = 4
    farmTitle.Parent = farmCard

    local farmToggle = Instance.new("TextButton")
    farmToggle.Size = UDim2.new(0, 84, 0, 28)
    farmToggle.Position = UDim2.new(0.5, -42, 0.5, -14)
    farmToggle.BackgroundColor3 = Color3.fromRGB(80, 45, 50)
    farmToggle.Text = "OFF"
    farmToggle.TextColor3 = Color3.fromRGB(255, 210, 210)
    farmToggle.Font = Enum.Font.GothamBold
    farmToggle.TextSize = 12
    farmToggle.ZIndex = 4
    farmToggle.Parent = farmCard
    local ftc = Instance.new("UICorner"); ftc.CornerRadius = UDim.new(0, 6); ftc.Parent = farmToggle

    local farmStatus = Instance.new("TextLabel")
    farmStatus.Size = UDim2.new(0, 120, 1, 0)
    farmStatus.Position = UDim2.new(1, -132, 0, 0)
    farmStatus.BackgroundTransparency = 1
    farmStatus.Text = "0"
    farmStatus.TextColor3 = Color3.fromRGB(200, 205, 220)
    farmStatus.Font = Enum.Font.Code
    farmStatus.TextSize = 12
    farmStatus.TextXAlignment = Enum.TextXAlignment.Right
    farmStatus.ZIndex = 4
    farmStatus.Parent = farmCard

    -- TP UP
    local tpRow = Instance.new("Frame")
    tpRow.Size = UDim2.new(1, -10, 0, 42)
    tpRow.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    tpRow.BackgroundTransparency = 0.2
    tpRow.BorderSizePixel = 0
    tpRow.LayoutOrder = 3
    tpRow.ZIndex = 3
    tpRow.Parent = scroll
    local trC = Instance.new("UICorner"); trC.CornerRadius = UDim.new(0, 8); trC.Parent = tpRow
    local trS = Instance.new("UIStroke"); trS.Color = Color3.fromRGB(180, 190, 210); trS.Thickness = 1; trS.Transparency = 0.6; trS.Parent = tpRow

    local tpBtn = Instance.new("TextButton")
    tpBtn.Size = UDim2.new(0, 200, 0, 30)
    tpBtn.Position = UDim2.new(0.5, -100, 0.5, -15)
    tpBtn.BackgroundColor3 = COLOR_OFF_BG
    tpBtn.TextColor3 = COLOR_OFF_TEXT
    tpBtn.Text = "TP UP"
    tpBtn.Font = Enum.Font.GothamBold
    tpBtn.TextSize = 13
    tpBtn.ZIndex = 4
    tpBtn.Parent = tpRow
    local tpc = Instance.new("UICorner"); tpc.CornerRadius = UDim.new(0, 6); tpc.Parent = tpBtn

    -- ========================================================
    -- DRAG
    -- ========================================================
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil

    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    titleBar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    local minimized = false
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        controls.Visible = not minimized
        main.Size = minimized
            and UDim2.new(0, CONFIG.PANEL_WIDTH, 0, CONFIG.TITLE_HEIGHT)
            or  UDim2.new(0, CONFIG.PANEL_WIDTH, 0, CONFIG.PANEL_HEIGHT)
    end)

    -- ========================================================
    -- TOGGLE SPEED
    -- ========================================================
    speedApply.MouseButton1Click:Connect(function()
        if STATE.speedEnabled then
            STATE.speedEnabled = false
            STATE.speedValue = CONFIG.DEFAULT_SPEED
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = CONFIG.DEFAULT_SPEED
            end
            setToggleVisual(speedApply, false)
        else
            local n = tonumber(speedBox.Text)
            if not n or n <= 0 then
                speedBox.Text = tostring(CONFIG.DEFAULT_SPEED)
                return
            end
            STATE.speedValue = n
            STATE.speedEnabled = true
            setToggleVisual(speedApply, true)
        end
    end)

    -- ========================================================
    -- TOGGLE POWERJUMP
    -- ========================================================
    jumpApply.MouseButton1Click:Connect(function()
        if STATE.jumpEnabled then
            STATE.jumpEnabled = false
            STATE.jumpValue = CONFIG.DEFAULT_JUMP
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.UseJumpPower = true
                hum.JumpPower = CONFIG.DEFAULT_JUMP
            end
            setToggleVisual(jumpApply, false)
        else
            local n = tonumber(jumpBox.Text)
            if not n or n <= 0 then
                jumpBox.Text = tostring(CONFIG.DEFAULT_JUMP)
                return
            end
            STATE.jumpValue = n
            STATE.jumpEnabled = true
            setToggleVisual(jumpApply, true)
        end
    end)

    -- ========================================================
    -- FARM TOGGLE (corregido)
    -- ========================================================
    farmToggle.MouseButton1Click:Connect(function()
        STATE.farmEnabled = not STATE.farmEnabled
        if STATE.farmEnabled then
            farmToggle.Text = "ON"
            farmToggle.BackgroundColor3 = COLOR_ON_BG
            farmToggle.TextColor3 = COLOR_ON_TEXT
        else
            farmToggle.Text = "OFF"
            farmToggle.BackgroundColor3 = Color3.fromRGB(80, 45, 50)
            farmToggle.TextColor3 = Color3.fromRGB(255, 210, 210)
        end
    end)

    -- ========================================================
    -- TP UP
    -- ========================================================
    tpBtn.MouseButton1Click:Connect(function()
        local char = player.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        hrp.CFrame = TP_CFRAME
        print("[Nazuna] TP UP aplicado")
    end)

    STATE.gui = { farmStatus = farmStatus }
    return screen
end

-- ============================================================
-- LOOP PRINCIPAL (CORREGIDO: respeta farmEnabled)
-- ============================================================
local function startLoop()
    RunService.Heartbeat:Connect(function()
        local char = player.Character
        if not char then return end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")

        if humanoid and STATE.speedEnabled then
            humanoid.WalkSpeed = STATE.speedValue
        end

        if STATE.jumpEnabled and humanoid and hrp then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = STATE.jumpValue
            if humanoid.FloorMaterial ~= Enum.Material.Air then
                humanoid.Jump = true
            end
        end

        -- Farm Trophy: SOLO si farmEnabled == true
        if STATE.farmEnabled then
            local remote = getRemote()
            if remote then
                for _ = 1, CONFIG.FARM_FIRES_PER_FRAME do
                    if not STATE.farmEnabled then break end -- corta si se desactiva a mitad del frame
                    pcall(function()
                        remote:FireServer(table.unpack(CONFIG.FARM_PAYLOAD))
                    end)
                    STATE.farmSent = STATE.farmSent + 1
                end
                if STATE.gui and STATE.gui.farmStatus then
                    STATE.gui.farmStatus.Text = tostring(STATE.farmSent)
                end
            end
        end
    end)
end

-- ============================================================
-- EJECUCIÓN: INTRO -> UI
-- ============================================================
task.spawn(function()
    playIntro()
    createGUI()
    startLoop()
    print("[Nazuna] GUI cargada correctamente tras la intro.")
end)
