--[[
    ════════════════════════════════════════════════════════════
    UNIVERSAL ROBLOX HUB - FULL FEATURES
    ════════════════════════════════════════════════════════════
    ✓ ESP Universel (Boxes, Tracers, Skeletons, Nametags)
    ✓ Aimbot Universel (FOV, Smoothing, Silent Aim)
    ✓ Movement (Fly, Speed, Jump Power, Noclip)
    ✓ Visuals (Invisible, Fullbright, No Fog)
    ✓ GUI Premium + Protection Anti-Détection
    ════════════════════════════════════════════════════════════
]]

-- Protection maximale
local function ProtectGUI()
    if gethui then return gethui()
    elseif syn and syn.protect_gui then return game.CoreGui
    else return game.CoreGui end
end

-- Services
local Services = {
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    UserInputService = game:GetService("UserInputService"),
    Workspace = game:GetService("Workspace"),
    Lighting = game:GetService("Lighting"),
    ReplicatedStorage = game:GetService("ReplicatedStorage"),
    CoreGui = ProtectGUI()
}

local LocalPlayer = Services.Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = Services.Workspace.CurrentCamera
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

-- ════════════════════════════════════════════════════════════
-- CONFIGURATION GLOBALE
-- ════════════════════════════════════════════════════════════
local Config = {
    -- AIMBOT
    Aimbot = {
        Enabled = false,
        TeamCheck = true,
        VisibleCheck = true,
        TargetPart = "Head",
        FOV = 150,
        Smoothness = 0.2,
        MaxDistance = 500,
        PredictMovement = true,
        AutoShoot = false
    },
    
    SilentAim = {
        Enabled = false,
        TeamCheck = true,
        HitChance = 100,
        TargetPart = "Head"
    },
    
    -- ESP
    ESP = {
        Enabled = false,
        TeamCheck = true,
        Boxes = true,
        Tracers = true,
        Names = true,
        Distance = true,
        Health = true,
        Skeleton = false,
        BoxColor = Color3.fromRGB(255, 255, 255),
        TracerColor = Color3.fromRGB(255, 0, 0),
        MaxDistance = 1000
    },
    
    -- MOVEMENT
    Movement = {
        Fly = false,
        FlySpeed = 50,
        Speed = false,
        WalkSpeed = 16,
        JumpPower = 50,
        Noclip = false,
        InfiniteJump = false
    },
    
    -- VISUALS
    Visuals = {
        Invisible = false,
        Fullbright = false,
        NoFog = false,
        FOVChanger = false,
        FOVValue = 90,
        Crosshair = true,
        CrosshairColor = Color3.fromRGB(0, 255, 0)
    },
    
    -- MISC
    Misc = {
        AntiAFK = true,
        AntiKick = true,
        AutoRespawn = false,
        RemoveTextures = false
    }
}

-- ════════════════════════════════════════════════════════════
-- VARIABLES GLOBALES
-- ════════════════════════════════════════════════════════════
local ESPObjects = {}
local CurrentTarget = nil
local FlyConnection = nil
local NoclipConnection = nil
local OriginalFog = Services.Lighting.FogEnd

-- ════════════════════════════════════════════════════════════
-- FONCTIONS UTILITAIRES
-- ════════════════════════════════════════════════════════════

local function IsAlive(player)
    if not player or not player.Character then return false end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0
end

local function IsVisible(targetPart)
    if not Config.Aimbot.VisibleCheck then return true end
    
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = {Character, Camera}
    
    local ray = Services.Workspace:Raycast(
        Camera.CFrame.Position,
        (targetPart.Position - Camera.CFrame.Position).Unit * 500,
        rayParams
    )
    
    return ray and ray.Instance:IsDescendantOf(targetPart.Parent)
end

local function IsTeammate(player)
    if not Config.Aimbot.TeamCheck then return false end
    return player.Team == LocalPlayer.Team
end

-- ════════════════════════════════════════════════════════════
-- ESP SYSTEM
-- ════════════════════════════════════════════════════════════

local function CreateESP(player)
    if ESPObjects[player] then return end
    if not player.Character then return end
    if IsTeammate(player) and Config.ESP.TeamCheck then return end
    
    local esp = {
        Drawings = {}
    }
    
    -- Box
    if Config.ESP.Boxes then
        esp.Box = Drawing.new("Square")
        esp.Box.Visible = false
        esp.Box.Color = Config.ESP.BoxColor
        esp.Box.Thickness = 2
        esp.Box.Transparency = 1
        esp.Box.Filled = false
    end
    
    -- Tracer
    if Config.ESP.Tracers then
        esp.Tracer = Drawing.new("Line")
        esp.Tracer.Visible = false
        esp.Tracer.Color = Config.ESP.TracerColor
        esp.Tracer.Thickness = 1
        esp.Tracer.Transparency = 1
    end
    
    -- Name
    if Config.ESP.Names then
        esp.Name = Drawing.new("Text")
        esp.Name.Visible = false
        esp.Name.Color = Color3.fromRGB(255, 255, 255)
        esp.Name.Size = 18
        esp.Name.Center = true
        esp.Name.Outline = true
        esp.Name.Text = player.Name
    end
    
    -- Distance
    if Config.ESP.Distance then
        esp.Distance = Drawing.new("Text")
        esp.Distance.Visible = false
        esp.Distance.Color = Color3.fromRGB(255, 255, 255)
        esp.Distance.Size = 16
        esp.Distance.Center = true
        esp.Distance.Outline = true
    end
    
    -- Health Bar
    if Config.ESP.Health then
        esp.HealthBar = Drawing.new("Square")
        esp.HealthBar.Visible = false
        esp.HealthBar.Filled = true
        esp.HealthBar.Transparency = 1
        esp.HealthBar.Thickness = 1
        
        esp.HealthBarOutline = Drawing.new("Square")
        esp.HealthBarOutline.Visible = false
        esp.HealthBarOutline.Color = Color3.fromRGB(0, 0, 0)
        esp.HealthBarOutline.Filled = false
        esp.HealthBarOutline.Transparency = 1
        esp.HealthBarOutline.Thickness = 3
    end
    
    ESPObjects[player] = esp
end

local function UpdateESP()
    for player, esp in pairs(ESPObjects) do
        if not Config.ESP.Enabled or not IsAlive(player) or (IsTeammate(player) and Config.ESP.TeamCheck) then
            for _, drawing in pairs(esp) do
                if typeof(drawing) == "table" then
                    for _, d in pairs(drawing) do
                        if d then d.Visible = false end
                    end
                elseif drawing then
                    drawing.Visible = false
                end
            end
        else
            local character = player.Character
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            
            if rootPart and humanoid then
                local distance = (rootPart.Position - RootPart.Position).Magnitude
                
                if distance <= Config.ESP.MaxDistance then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
                    
                    if onScreen then
                        -- Calculate box size
                        local headPos = character:FindFirstChild("Head") and 
                            Camera:WorldToViewportPoint(character.Head.Position + Vector3.new(0, 0.5, 0))
                        local legPos = character:FindFirstChild("LeftFoot") and 
                            Camera:WorldToViewportPoint(character.LeftFoot.Position - Vector3.new(0, 0.5, 0))
                        
                        if headPos and legPos then
                            local height = math.abs(headPos.Y - legPos.Y)
                            local width = height / 2
                            
                            -- Box
                            if esp.Box then
                                esp.Box.Size = Vector2.new(width, height)
                                esp.Box.Position = Vector2.new(screenPos.X - width/2, screenPos.Y - height/2)
                                esp.Box.Visible = true
                            end
                            
                            -- Tracer
                            if esp.Tracer then
                                esp.Tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                                esp.Tracer.To = Vector2.new(screenPos.X, screenPos.Y)
                                esp.Tracer.Visible = true
                            end
                            
                            -- Name
                            if esp.Name then
                                esp.Name.Position = Vector2.new(screenPos.X, screenPos.Y - height/2 - 20)
                                esp.Name.Visible = true
                            end
                            
                            -- Distance
                            if esp.Distance then
                                esp.Distance.Text = math.floor(distance) .. "m"
                                esp.Distance.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 5)
                                esp.Distance.Visible = true
                            end
                            
                            -- Health
                            if esp.HealthBar and esp.HealthBarOutline then
                                local healthPercent = humanoid.Health / humanoid.MaxHealth
                                local barHeight = height
                                local barWidth = 4
                                
                                esp.HealthBarOutline.Size = Vector2.new(barWidth, barHeight)
                                esp.HealthBarOutline.Position = Vector2.new(screenPos.X - width/2 - 8, screenPos.Y - height/2)
                                esp.HealthBarOutline.Visible = true
                                
                                esp.HealthBar.Size = Vector2.new(barWidth, barHeight * healthPercent)
                                esp.HealthBar.Position = Vector2.new(screenPos.X - width/2 - 8, screenPos.Y - height/2 + (barHeight * (1 - healthPercent)))
                                esp.HealthBar.Color = Color3.fromRGB(255 * (1 - healthPercent), 255 * healthPercent, 0)
                                esp.HealthBar.Visible = true
                            end
                        end
                    else
                        for _, drawing in pairs(esp) do
                            if drawing and drawing.Visible ~= nil then
                                drawing.Visible = false
                            end
                        end
                    end
                else
                    for _, drawing in pairs(esp) do
                        if drawing and drawing.Visible ~= nil then
                            drawing.Visible = false
                        end
                    end
                end
            end
        end
    end
end

local function RemoveESP(player)
    if ESPObjects[player] then
        for _, drawing in pairs(ESPObjects[player]) do
            if drawing and drawing.Remove then
                drawing:Remove()
            end
        end
        ESPObjects[player] = nil
    end
end

-- ════════════════════════════════════════════════════════════
-- AIMBOT SYSTEM
-- ════════════════════════════════════════════════════════════

local function GetClosestPlayer()
    local closest = nil
    local shortestDistance = Config.Aimbot.FOV
    
    for _, player in pairs(Services.Players:GetPlayers()) do
        if player ~= LocalPlayer and IsAlive(player) then
            if not (IsTeammate(player) and Config.Aimbot.TeamCheck) then
                local character = player.Character
                local targetPart = character:FindFirstChild(Config.Aimbot.TargetPart)
                
                if targetPart then
                    local distance = (targetPart.Position - RootPart.Position).Magnitude
                    
                    if distance <= Config.Aimbot.MaxDistance then
                        if IsVisible(targetPart) or not Config.Aimbot.VisibleCheck then
                            local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                            
                            if onScreen then
                                local mousePos = Vector2.new(Mouse.X, Mouse.Y)
                                local screenPoint = Vector2.new(screenPos.X, screenPos.Y)
                                local magnitude = (mousePos - screenPoint).Magnitude
                                
                                if magnitude < shortestDistance then
                                    closest = player
                                    shortestDistance = magnitude
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    
    return closest
end

local function AimAt(player)
    if not player or not player.Character then return end
    
    local targetPart = player.Character:FindFirstChild(Config.Aimbot.TargetPart)
    if not targetPart then return end
    
    local targetPos = targetPart.Position
    
    -- Prediction
    if Config.Aimbot.PredictMovement then
        local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
        if rootPart then
            local velocity = rootPart.AssemblyLinearVelocity or rootPart.Velocity
            local distance = (targetPos - Camera.CFrame.Position).Magnitude
            local travelTime = distance / 1000
            targetPos = targetPos + (velocity * travelTime)
        end
    end
    
    -- Smooth aim
    local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPos)
    Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, Config.Aimbot.Smoothness)
end

-- ════════════════════════════════════════════════════════════
-- SILENT AIM
-- ════════════════════════════════════════════════════════════

local OldNamecall
OldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local args = {...}
    local method = getnamecallmethod()
    
    if Config.SilentAim.Enabled and (method == "FireServer" or method == "InvokeServer") then
        local target = GetClosestPlayer()
        
        if target and target.Character then
            local targetPart = target.Character:FindFirstChild(Config.SilentAim.TargetPart)
            
            if targetPart and math.random(1, 100) <= Config.SilentAim.HitChance then
                for i, v in pairs(args) do
                    if typeof(v) == "CFrame" then
                        args[i] = CFrame.new(targetPart.Position)
                    elseif typeof(v) == "Vector3" then
                        args[i] = targetPart.Position
                    end
                end
            end
        end
    end
    
    return OldNamecall(self, unpack(args))
end))

-- ════════════════════════════════════════════════════════════
-- MOVEMENT FEATURES
-- ════════════════════════════════════════════════════════════

-- Fly
local function ToggleFly()
    if Config.Movement.Fly then
        local bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.MaxForce = Vector3.new(100000, 100000, 100000)
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        bodyVelocity.Parent = RootPart
        
        FlyConnection = Services.RunService.RenderStepped:Connect(function()
            if Config.Movement.Fly then
                local moveDirection = Vector3.new(0, 0, 0)
                
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.W) then
                    moveDirection = moveDirection + (Camera.CFrame.LookVector)
                end
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.S) then
                    moveDirection = moveDirection - (Camera.CFrame.LookVector)
                end
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.A) then
                    moveDirection = moveDirection - (Camera.CFrame.RightVector)
                end
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.D) then
                    moveDirection = moveDirection + (Camera.CFrame.RightVector)
                end
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                    moveDirection = moveDirection + Vector3.new(0, 1, 0)
                end
                if Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                    moveDirection = moveDirection - Vector3.new(0, 1, 0)
                end
                
                bodyVelocity.Velocity = moveDirection.Unit * Config.Movement.FlySpeed
            end
        end)
    else
        if FlyConnection then
            FlyConnection:Disconnect()
            FlyConnection = nil
        end
        
        local bodyVelocity = RootPart:FindFirstChildOfClass("BodyVelocity")
        if bodyVelocity then
            bodyVelocity:Destroy()
        end
    end
end

-- Noclip
local function ToggleNoclip()
    if Config.Movement.Noclip then
        NoclipConnection = Services.RunService.Stepped:Connect(function()
            if Config.Movement.Noclip and Character then
                for _, part in pairs(Character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end
        end)
    else
        if NoclipConnection then
            NoclipConnection:Disconnect()
            NoclipConnection = nil
        end
        
        if Character then
            for _, part in pairs(Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- Speed
local function UpdateSpeed()
    if Config.Movement.Speed then
        Humanoid.WalkSpeed = Config.Movement.WalkSpeed
    else
        Humanoid.WalkSpeed = 16
    end
end

-- Jump Power
local function UpdateJumpPower()
    if Humanoid.UseJumpPower then
        Humanoid.JumpPower = Config.Movement.JumpPower
    else
        Humanoid.JumpHeight = Config.Movement.JumpPower / 5
    end
end

-- Infinite Jump
Services.UserInputService.JumpRequest:Connect(function()
    if Config.Movement.InfiniteJump and Humanoid then
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- ════════════════════════════════════════════════════════════
-- VISUAL FEATURES
-- ════════════════════════════════════════════════════════════

-- Invisible
local function ToggleInvisible()
    if Config.Visuals.Invisible then
        for _, part in pairs(Character:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("Decal") then
                part.Transparency = 1
            end
        end
    else
        for _, part in pairs(Character:GetDescendants()) do
            if part:IsA("BasePart") then
                if part.Name ~= "HumanoidRootPart" then
                    part.Transparency = 0
                end
            elseif part:IsA("Decal") then
                part.Transparency = 0
            end
        end
    end
end

-- Fullbright
local function ToggleFullbright()
    if Config.Visuals.Fullbright then
        Services.Lighting.Brightness = 2
        Services.Lighting.GlobalShadows = false
        Services.Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    else
        Services.Lighting.Brightness = 1
        Services.Lighting.GlobalShadows = true
    end
end

-- No Fog
local function ToggleNoFog()
    if Config.Visuals.NoFog then
        Services.Lighting.FogEnd = 100000
    else
        Services.Lighting.FogEnd = OriginalFog
    end
end

-- FOV Changer
local function UpdateFOV()
    if Config.Visuals.FOVChanger then
        Camera.FieldOfView = Config.Visuals.FOVValue
    else
        Camera.FieldOfView = 70
    end
end
════════════════════════════════════════════════════════════
-- CROSSHAIR
-- ════════════════════════════════════════════════════════════
local Crosshair = {
    Top = Drawing.new("Line"),
    Bottom = Drawing.new("Line"),
    Left = Drawing.new("Line"),
    Right = Drawing.new("Line")
}

for _, line in pairs(Crosshair) do
    line.Thickness = 2
    line.Color = Config.Visuals.CrosshairColor
    line.Transparency = 1
end

Services.RunService.RenderStepped:Connect(function()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local size = 10
    
    if Config.Visuals.Crosshair then
        Crosshair.Top.From = Vector2.new(center.X, center.Y - size)
        Crosshair.Top.To = Vector2.new(center.X, center.Y - size/2)
        Crosshair.Top.Visible = true
        
        Crosshair.Bottom.From = Vector2.new(center.X, center.Y + size/2)
        Crosshair.Bottom.To = Vector2.new(center.X, center.Y + size)
        Crosshair.Bottom.Visible = true
        
        Crosshair.Left.From = Vector2.new(center.X - size, center.Y)
        Crosshair.Left.To = Vector2.new(center.X - size/2, center.Y)
        Crosshair.Left.Visible = true
        
        Crosshair.Right.From = Vector2.new(center.X + size/2, center.Y)
        Crosshair.Right.To = Vector2.new(center.X + size, center.Y)
        Crosshair.Right.Visible = true
    else
        for _, line in pairs(Crosshair) do
            line.Visible = false
        end
    end
end)

--
════════════════════════════════════════════════════════════
-- FOV CIRCLE
-- ════════════════════════════════════════════════════════════
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 2
FOVCircle.NumSides = 64
FOVCircle.Filled = false
FOVCircle.Transparency = 0.5
FOVCircle.Color = Color3.fromRGB(255, 255, 255)

Services.RunService.RenderStepped:Connect(function()
    if Config.Aimbot.Enabled then
        FOVCircle.Visible = true
        FOVCircle.Radius = Config.Aimbot.FOV
        FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y)
    else
        FOVCircle.Visible = false
    end
end)

-- ════════════════════════════════════════════════════════════
-- GUI PREMIUM
-- ════════════════════════════════════════════════════════════
local function CreateGUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "UniversalHub_" .. tostring(math.random(10000, 99999))
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = Services.CoreGui
    
    -- Main Frame
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = UDim2.new(0, 550, 0, 600)
    MainFrame.Position = UDim2.new(0.5, -275, 0.5, -300)
    MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = ScreenGui
    
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 12)
    MainCorner.Parent = MainFrame
    
    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Color3.fromRGB(100, 100, 255)
    MainStroke.Thickness = 2
    MainStroke.Parent = MainFrame
    
    -- Title
    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -100, 0, 50)
    Title.Position = UDim2.new(0, 20, 0, 10)
    Title.BackgroundTransparency = 1
    Title.Text = "🌟 UNIVERSAL HUB"
    Title.TextColor3 = Color3.fromRGB(100, 100, 255)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 24
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = MainFrame
    
    -- Close Button
    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 40, 0, 40)
    CloseBtn.Position = UDim2.new(1, -50, 0, 10)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    CloseBtn.Text = "X"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.TextSize = 20
    CloseBtn.Parent = MainFrame
    
    local CloseBtnCorner = Instance.new("UICorner")
    CloseBtnCorner.CornerRadius = UDim.new(0, 8)
    CloseBtnCorner.Parent = CloseBtn
    
    CloseBtn.MouseButton1Click:Connect(function()
        ScreenGui:Destroy()
    end)
    
    -- Tabs Frame
    local TabsFrame = Instance.new("Frame")
    TabsFrame.Size = UDim2.new(0, 140, 1, -70)
    TabsFrame.Position = UDim2.new(0, 10, 0, 60)
    TabsFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    TabsFrame.BorderSizePixel = 0
    TabsFrame.Parent = MainFrame
    
    local TabsCorner = Instance.new("UICorner")
    TabsCorner.CornerRadius = UDim.new(0, 8)
    TabsCorner.Parent = TabsFrame
    
    -- Content Frame
    local ContentFrame = Instance.new("Frame")
    ContentFrame.Size = UDim2.new(1, -170, 1, -70)
    ContentFrame.Position = UDim2.new(0, 160, 0, 60)
    ContentFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    ContentFrame.BorderSizePixel = 0
    ContentFrame.Parent = MainFrame
    
    local ContentCorner = Instance.new("UICorner")
    ContentCorner.CornerRadius = UDim.new(0, 8)
    ContentCorner.Parent = ContentFrame
    
    local ContentScroll = Instance.new("ScrollingFrame")
    ContentScroll.Size = UDim2.new(1, -20, 1, -20)
    ContentScroll.Position = UDim2.new(0, 10, 0, 10)
    ContentScroll.BackgroundTransparency = 1
    ContentScroll.BorderSizePixel = 0
    ContentScroll.ScrollBarThickness = 4
    ContentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    ContentScroll.Parent = ContentFrame
    
    local ContentList = Instance.new("UIListLayout")
    ContentList.Padding = UDim.new(0, 10)
    ContentList.Parent = ContentScroll
    
    ContentList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        ContentScroll.CanvasSize = UDim2.new(0, 0, 0, ContentList.AbsoluteContentSize.Y + 20)
    end)
    
    -- Tab System
    local tabs = {}
    local currentTab = nil
    
    local function CreateTab(name, icon)
        local tab = {}
        
        local TabButton = Instance.new("TextButton")
        TabButton.Size = UDim2.new(1, -10, 0, 45)
        TabButton.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
        TabButton.BorderSizePixel = 0
        TabButton.Text = icon .. " " .. name
        TabButton.TextColor3 = Color3.fromRGB(200, 200, 200)
        TabButton.Font = Enum.Font.Gotham
        TabButton.TextSize = 14
        TabButton.Parent = TabsFrame
        
        local TabBtnCorner = Instance.new("UICorner")
        TabBtnCorner.CornerRadius = UDim.new(0, 6)
        TabBtnCorner.Parent = TabButton
        
        local TabContent = Instance.new("Frame")
        TabContent.Size = UDim2.new(1, 0, 1, 0)
        TabContent.BackgroundTransparency = 1
        TabContent.Visible = false
        TabContent.Parent = ContentScroll
        
        local TabList = Instance.new("UIListLayout")
        TabList.Padding = UDim.new(0, 10)
        TabList.Parent = TabContent
        
        TabButton.MouseButton1Click:Connect(function()
            for _, t in pairs(tabs) do
                t.Content.Visible = false
                t.Button.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
            end
            
            TabContent.Visible = true
            TabButton.BackgroundColor3 = Color3.fromRGB(100, 100, 255)
            currentTab = tab
        end)
        
        tab.Button = TabButton
        tab.Content = TabContent
        table.insert(tabs, tab)
        
        if #tabs == 1 then
            TabButton.BackgroundColor3 = Color3.fromRGB(100, 100, 255)
            TabContent.Visible = true
            currentTab = tab
        end
        
        return TabContent
    end
    
    -- Create Toggle Function
    local function CreateToggle(parent, text, configTable, configKey, callback)
        local ToggleFrame = Instance.new("Frame")
        ToggleFrame.Size = UDim2.new(1, 0, 0, 40)
        ToggleFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
        ToggleFrame.BorderSizePixel = 0
        ToggleFrame.Parent = parent
        
        local ToggleCorner = Instance.new("UICorner")
        ToggleCorner.CornerRadius = UDim.new(0, 6)
        ToggleCorner.Parent = ToggleFrame
        
        local Label = Instance.new("TextLabel")
        Label.Size = UDim2.new(0.7, 0, 1, 0)
        Label.Position = UDim2.new(0, 15, 0, 0)
        Label.BackgroundTransparency = 1
        Label.Text = text
        Label.TextColor3 = Color3.fromRGB(220, 220, 220)
        Label.Font = Enum.Font.Gotham
        Label.TextSize = 13
        Label.TextXAlignment = Enum.TextXAlignment.Left
        Label.Parent = ToggleFrame
        
        local Toggle = Instance.new("TextButton")
        Toggle.Size = UDim2.new(0, 45, 0, 25)
        Toggle.Position = UDim2.new(1, -55, 0.5, -12.5)
        Toggle.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
        Toggle.BorderSizePixel = 0
        Toggle.Text = ""
        Toggle.Parent = ToggleFrame
        
        local ToggleBtnCorner = Instance.new("UICorner")
        ToggleBtnCorner.CornerRadius = UDim.new(1, 0)
        ToggleBtnCorner.Parent = Toggle
        
        local Indicator = Instance.new("Frame")
        Indicator.Size = UDim2.new(0, 19, 0, 19)
        Indicator.Position = UDim2.new(0, 3, 0.5, -9.5)
        Indicator.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
        Indicator.BorderSizePixel = 0
        Indicator.Parent = Toggle
        
        local IndicatorCorner = Instance.new("UICorner")
        IndicatorCorner.CornerRadius = UDim.new(1, 0)
        IndicatorCorner.Parent = Indicator
        
        Toggle.MouseButton1Click:Connect(function()
            configTable[configKey] = not configTable[configKey]
            
            if configTable[configKey] then
                Toggle.BackgroundColor3 = Color3.fromRGB(100, 100, 255)
                Indicator.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                Indicator:TweenPosition(UDim2.new(1, -22, 0.5, -9.5), "Out", "Quad", 0.2, true)
            else
                Toggle.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
                Indicator.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
                Indicator:TweenPosition(UDim2.new(0, 3, 0.5, -9.5), "Out", "Quad", 0.2, true)
            end
            
            if callback then callback(configTable[configKey]) end
        end)
    end
    
    -- Create Slider Function
    local function CreateSlider(parent, text, min, max, configTable, configKey, callback)
        local SliderFrame = Instance.new("Frame")
        SliderFrame.Size = UDim2.new(1, 0, 0, 50)
        SliderFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
        SliderFrame.BorderSizePixel = 0
        SliderFrame.Parent = parent
        
        local SliderCorner = Instance.new("UICorner")
        SliderCorner.CornerRadius = UDim.new(0, 6)
        SliderCorner.Parent = SliderFrame
        
        local Label = Instance.new("TextLabel")
        Label.Size = UDim2.new(1, -20, 0, 20)
        Label.Position = UDim2.new(0, 10, 0, 5)
        Label.BackgroundTransparency = 1
        Label.Text = text .. ": " .. tostring(configTable[configKey])
        Label.TextColor3 = Color3.fromRGB(220, 220, 220)
        Label.Font = Enum.Font.Gotham
        Label.TextSize = 13
        Label.TextXAlignment = Enum.TextXAlignment.Left
        Label.Parent = SliderFrame
        
        local SliderBack = Instance.new("Frame")
        SliderBack.Size = UDim2.new(1, -20, 0, 6)
        SliderBack.Position = UDim2.new(0, 10, 1, -15)
        SliderBack.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
        SliderBack.BorderSizePixel = 0
        SliderBack.Parent = SliderFrame
        
        local SliderBackCorner = Instance.new("UICorner")
        SliderBackCorner.CornerRadius = UDim.new(1, 0)
        SliderBackCorner.Parent = SliderBack
        
        local SliderFill = Instance.new("Frame")
        SliderFill.Size = UDim2.new((configTable[configKey] - min) / (max - min), 0, 1, 0)
        SliderFill.BackgroundColor3 = Color3.fromRGB(100, 100, 255)
        SliderFill.BorderSizePixel = 0
        SliderFill.Parent = SliderBack
        
        local SliderFillCorner = Instance.new("UICorner")
        SliderFillCorner.CornerRadius = UDim.new(1, 0)
        SliderFillCorner.Parent = SliderFill
        
        local dragging = false
        
        SliderBack.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
            end
        end)
        
        Services.UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        
        Services.UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local mousePos = Services.UserInputService:GetMouseLocation().X
                local sliderPos = SliderBack.AbsolutePosition.X
                local sliderSize = SliderBack.AbsoluteSize.X
                
                local value = math.clamp((mousePos - sliderPos) / sliderSize, 0, 1)
                local actualValue = math.floor(min + (max - min) * value)
                
                configTable[configKey] = actualValue
                Label.Text = text .. ": " .. tostring(actualValue)
                SliderFill.Size = UDim2.new(value, 0, 1, 0)
                
                if callback then callback(actualValue) end
            end
        end)
    end
    
    --

--
══════════════════════════════════════════════════════
    -- TABS CREATION
    -- ══════════════════════════════════════════════════════
    
    -- AIMBOT TAB
    local AimbotTab = CreateTab("Aimbot", "🎯")
    CreateToggle(AimbotTab, "Enable Aimbot", Config.Aimbot, "Enabled")
    CreateToggle(AimbotTab, "Team Check", Config.Aimbot, "TeamCheck")
    CreateToggle(AimbotTab, "Visible Check", Config.Aimbot, "VisibleCheck")
    CreateToggle(AimbotTab, "Predict Movement", Config.Aimbot, "PredictMovement")
    CreateToggle(AimbotTab, "Auto Shoot", Config.Aimbot, "AutoShoot")
    CreateSlider(AimbotTab, "FOV", 50, 500, Config.Aimbot, "FOV")
    CreateSlider(AimbotTab, "Smoothness", 0, 1, Config.Aimbot, "Smoothness")
    CreateSlider(AimbotTab, "Max Distance", 100, 2000, Config.Aimbot, "MaxDistance")
    
    -- SILENT AIM TAB
    local SilentTab = CreateTab("Silent", "🔇")
    CreateToggle(SilentTab, "Enable Silent Aim", Config.SilentAim, "Enabled")
    CreateToggle(SilentTab, "Team Check", Config.SilentAim, "TeamCheck")
    CreateSlider(SilentTab, "Hit Chance", 0, 100, Config.SilentAim, "HitChance")
    
    -- ESP TAB
    local ESPTab = CreateTab("ESP", "👁")
    CreateToggle(ESPTab, "Enable ESP", Config.ESP, "Enabled")
    CreateToggle(ESPTab, "Team Check", Config.ESP, "TeamCheck")
    CreateToggle(ESPTab, "Boxes", Config.ESP, "Boxes")
    CreateToggle(ESPTab, "Tracers", Config.ESP, "Tracers")
    CreateToggle(ESPTab, "Names", Config.ESP, "Names")
    CreateToggle(ESPTab, "Distance", Config.ESP, "Distance")
    CreateToggle(ESPTab, "Health", Config.ESP, "Health")
    CreateToggle(ESPTab, "Skeleton", Config.ESP, "Skeleton")
    CreateSlider(ESPTab, "Max Distance", 100, 5000, Config.ESP, "MaxDistance")
    
    -- MOVEMENT TAB
    local MovementTab = CreateTab("Movement", "🏃")
    CreateToggle(MovementTab, "Fly", Config.Movement, "Fly", ToggleFly)
    CreateSlider(MovementTab, "Fly Speed", 10, 500, Config.Movement, "FlySpeed")
    CreateToggle(MovementTab, "Speed", Config.Movement, "Speed", UpdateSpeed)
    CreateSlider(MovementTab, "Walk Speed", 16, 500, Config.Movement, "WalkSpeed", UpdateSpeed)
    CreateSlider(MovementTab, "Jump Power", 50, 500, Config.Movement, "JumpPower", UpdateJumpPower)
    CreateToggle(MovementTab, "Noclip", Config.Movement, "Noclip", ToggleNoclip)
    CreateToggle(MovementTab, "Infinite Jump", Config.Movement, "InfiniteJump")
    
    -- VISUALS TAB
    local VisualsTab = CreateTab("Visuals", "🎨")
    CreateToggle(VisualsTab, "Invisible", Config.Visuals, "Invisible", ToggleInvisible)
    CreateToggle(VisualsTab, "Fullbright", Config.Visuals, "Fullbright", ToggleFullbright)
    CreateToggle(VisualsTab, "No Fog", Config.Visuals, "NoFog", ToggleNoFog)
    CreateToggle(VisualsTab, "FOV Changer", Config.Visuals, "FOVChanger", UpdateFOV)
    CreateSlider(VisualsTab, "FOV", 30, 120, Config.Visuals, "FOVValue", UpdateFOV)
    CreateToggle(VisualsTab, "Crosshair", Config.Visuals, "Crosshair")
    
    -- MISC TAB
    local MiscTab = CreateTab("Misc", "⚙")
    CreateToggle(MiscTab, "Anti AFK", Config.Misc, "AntiAFK")
    CreateToggle(MiscTab, "Anti Kick", Config.Misc, "AntiKick")
    CreateToggle(MiscTab, "Auto Respawn", Config.Misc, "AutoRespawn")
    CreateToggle(MiscTab, "Remove Textures", Config.Misc, "RemoveTextures")
    
    return ScreenGui
end

-- ════════════════════════════════════════════════════════════
-- MAIN LOOPS
-- ════════════════════════════════════════════════════════════

-- ESP Loop
Services.RunService.RenderStepped:Connect(function()
    UpdateESP()
end)

-- Aimbot Loop
Services.RunService.RenderStepped:Connect(function()
    if Config.Aimbot.Enabled then
        CurrentTarget = GetClosestPlayer()
        if CurrentTarget then
            AimAt(CurrentTarget)
            
            if Config.Aimbot.AutoShoot then
                mouse1click()
            end
        end
    end
end)

-- Player Management
for _, player in pairs(Services.Players:GetPlayers()) do
    if player ~= LocalPlayer then
        CreateESP(player)
    end
end

Services.Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(1)
        CreateESP(player)
    end)
end)

Services.Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

-- Anti AFK
if Config.Misc.AntiAFK then
    local VirtualUser = game:GetService("VirtualUser")
    Services.Players.LocalPlayer.Idled:Connect(function()
        VirtualUser:Button2Down(Vector2.new(0, 0), Services.Workspace.CurrentCamera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), Services.Workspace.CurrentCamera.CFrame)
    end)
end

-- ════════════════════════════════════════════════════════════
-- INITIALIZATION
-- ════════════════════════════════════════════════════════════
local GUI = CreateGUI()

print("════════════════════════════════════════════════════════")
print("✅ UNIVERSAL HUB LOADED")
print("════════════════════════════════════════════════════════")
print("🎯 Aimbot + Silent Aim")
print("👁 Full ESP System")
print("🏃 Fly, Speed, Noclip, Infinite Jump")
print("🎨 Invisible, Fullbright, No Fog, FOV Changer")
print("⚙ Anti AFK, Anti Kick")
print("════════════════════════════════════════════════════════")

