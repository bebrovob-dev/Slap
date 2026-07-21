-- ========================================
--  СКРИПТ: "НАЙДИ КТО УДАРИЛ" v2.0
--  ДЛЯ DELTA EXECUTOR (МОБИЛЬНЫЙ)
--  АВТОР: dexst3rmorgan 🔥
-- ========================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ===== ПРОВЕРКА НА DELTA =====
if not syn and not getexecutorname then
    warn("Запусти скрипт через Delta Executor!")
end

-- ===== НАСТРОЙКИ =====
local Settings = {
    AutoDodge = true,
    AutoGuess = true,
    ShowESP = true,
    DodgeCooldown = 1.2,
    GuessDelay = 1.5,
    DodgeDistance = 6,
    UseMobileUI = true,
}

-- ===== ПЕРЕМЕННЫЕ =====
local lastDodge = 0
local lastSlapTime = 0
local espObjects = {}
local gui = nil
local isInitialized = false

-- ===== ФУНКЦИЯ: ОТПРАВКА В ЧАТ (ДЛЯ DELTA) =====
local function SendChat(text)
    local success, err = pcall(function()
        local chat = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        if chat then
            local say = chat:FindFirstChild("SayMessageRequest")
            if say then
                say:FireServer(text, "All")
            else
                -- Альтернативный метод для некоторых игр
                game:GetService("ReplicatedStorage"):FindFirstChild("Chat"):FireServer(text)
            end
        end
    end)
    if not success then
        print("[ОШИБКА ЧАТА] " .. tostring(err))
    end
end

-- ===== ФУНКЦИЯ: УГАДЫВАНИЕ =====
local function GuessWho()
    if not Settings.AutoGuess then return end
    
    local players = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") then
            local humanoid = player.Character:FindFirstChild("Humanoid")
            if humanoid and humanoid.Health > 0 then
                table.insert(players, player)
            end
        end
    end
    
    if #players > 0 then
        local randomPlayer = players[math.random(1, #players)]
        task.wait(Settings.GuessDelay)
        SendChat("/me " .. randomPlayer.Name .. " ударил меня!")
        print("[УГАДАЛ] " .. randomPlayer.Name)
        
        -- Вибрация на телефоне
        pcall(function()
            game:GetService("VibrationService"):Vibrate(100)
        end)
    else
        print("[УГАДЫВАНИЕ] Нет доступных игроков")
    end
end

-- ===== ФУНКЦИЯ: ДОДЖ (ОПТИМИЗИРОВАН ДЛЯ DELTA) =====
local function Dodge()
    if not Settings.AutoDodge then return end
    if tick() - lastDodge < Settings.DodgeCooldown then return end
    
    local char = LocalPlayer.Character
    if not char then return end
    
    local root = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChild("Humanoid")
    if not root or not humanoid then return end
    
    -- Поиск ближайшего врага
    local nearest = nil
    local minDist = math.huge
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local enemyChar = player.Character
            if enemyChar and enemyChar:FindFirstChild("HumanoidRootPart") then
                local rootPart = enemyChar:FindFirstChild("HumanoidRootPart")
                if rootPart then
                    local dist = (rootPart.Position - root.Position).Magnitude
                    if dist < minDist and dist < 30 then
                        nearest = enemyChar
                        minDist = dist
                    end
                end
            end
        end
    end
    
    if nearest then
        local enemyRoot = nearest:FindFirstChild("HumanoidRootPart")
        if enemyRoot then
            -- Направление от врага
            local dir = (root.Position - enemyRoot.Position).Unit
            dir = Vector3.new(dir.X, 0, dir.Z).Unit
            
            -- Случайное смещение влево/вправо
            if math.random(1, 2) == 1 then
                local right = Camera.CFrame.RightVector
                dir = (dir + right * 0.5).Unit
            else
                local left = -Camera.CFrame.RightVector
                dir = (dir + left * 0.5).Unit
            end
            
            -- Рывок
            local targetPos = root.Position + dir * Settings.DodgeDistance
            humanoid:MoveTo(targetPos)
            
            -- Прыжок для уклонения
            if humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
                humanoid.Jump = true
            end
            
            lastDodge = tick()
            
            -- Вибрация
            pcall(function()
                game:GetService("VibrationService"):Vibrate(80)
            end)
        end
    end
end

-- ===== ESP: ПОДСВЕТКА ИГРОКОВ (ДЛЯ DELTA) =====
local function CreateESP()
    if not Settings.ShowESP then return end
    
    -- Очистка старых объектов
    for _, obj in pairs(espObjects) do
        if obj and obj.Parent then
            pcall(function()
                obj:Destroy()
            end)
        end
    end
    espObjects = {}
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local head = player.Character:FindFirstChild("Head")
            if head then
                -- Создаём билборд с именем
                local billboard = Instance.new("BillboardGui")
                billboard.Size = UDim2.new(0, 50, 0, 25)
                billboard.StudsOffset = Vector3.new(0, 2.5, 0)
                billboard.AlwaysOnTop = true
                billboard.Parent = head
                
                -- Фон
                local bg = Instance.new("Frame")
                bg.Size = UDim2.new(1, 0, 1, 0)
                bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
                bg.BackgroundTransparency = 0.5
                bg.BorderSizePixel = 0
                bg.Parent = billboard
                
                local bgCorners = Instance.new("UICorner")
                bgCorners.CornerRadius = UDim.new(0, 5)
                bgCorners.Parent = bg
                
                -- Текст
                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.Text = player.Name
                label.TextColor3 = Color3.new(1, 0, 0)
                label.TextStrokeTransparency = 0.3
                label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                label.Font = Enum.Font.Bold
                label.TextScaled = true
                label.Parent = billboard
                
                table.insert(espObjects, billboard)
            end
        end
    end
end

-- ===== ОТСЛЕЖИВАНИЕ УДАРА =====
local function CheckSlap()
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChild("Humanoid")
        if humanoid then
            local currentHealth = humanoid.Health
            local maxHealth = humanoid.MaxHealth
            
            if currentHealth < maxHealth and currentHealth > 0 then
                if tick() - lastSlapTime > 3 then
                    lastSlapTime = tick()
                    if Settings.AutoGuess then
                        task.wait(0.5)
                        GuessWho()
                    end
                end
            end
        end
    end
end

-- ===== СОЗДАНИЕ МЕНЮ (ОПТИМИЗИРОВАНО ДЛЯ DELTA) =====
local function CreateGUI()
    -- Проверка, существует ли уже GUI
    if gui then
        gui:Destroy()
        gui = nil
    end
    
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "Dexst3rmorganGUI"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    gui = screenGui
    
    -- Основной фрейм
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 320, 0, 400)
    frame.Position = UDim2.new(0.5, -160, 0.5, -200)
    frame.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Parent = screenGui
    
    -- Скругление
    local corners = Instance.new("UICorner")
    corners.CornerRadius = UDim.new(0, 20)
    corners.Parent = frame
    
    -- Тень (эффект для красоты)
    local shadow = Instance.new("Frame")
    shadow.Size = UDim2.new(1, 10, 1, 10)
    shadow.Position = UDim2.new(0, -5, 0, -5)
    shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    shadow.BackgroundTransparency = 0.5
    shadow.BorderSizePixel = 0
    shadow.ZIndex = 0
    shadow.Parent = frame
    
    local shadowCorners = Instance.new("UICorner")
    shadowCorners.CornerRadius = UDim.new(0, 20)
    shadowCorners.Parent = shadow
    
    -- Заголовок с автором
    local titleBg = Instance.new("Frame")
    titleBg.Size = UDim2.new(1, 0, 0, 60)
    titleBg.BackgroundColor3 = Color3.fromRGB(200, 30, 30)
    titleBg.BackgroundTransparency = 0.3
    titleBg.BorderSizePixel = 0
    titleBg.Parent = frame
    
    local titleCorners = Instance.new("UICorner")
    titleCorners.CornerRadius = UDim.new(0, 20)
    titleCorners.Parent = titleBg
    
    -- Автор
    local authorLabel = Instance.new("TextLabel")
    authorLabel.Size = UDim2.new(1, 0, 0.6, 0)
    authorLabel.Position = UDim2.new(0, 0, 0.1, 0)
    authorLabel.BackgroundTransparency = 1
    authorLabel.Text = "🔥 dexst3rmorgan 🔥"
    authorLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    authorLabel.TextScaled = true
    authorLabel.Font = Enum.Font.GothamBold
    authorLabel.TextStrokeTransparency = 0
    authorLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    authorLabel.Parent = titleBg
    
    -- Подзаголовок
    local subLabel = Instance.new("TextLabel")
    subLabel.Size = UDim2.new(1, 0, 0.3, 0)
    subLabel.Position = UDim2.new(0, 0, 0.65, 0)
    subLabel.BackgroundTransparency = 1
    subLabel.Text = "Найди Кто Ударил | Delta"
    subLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    subLabel.TextScaled = true
    subLabel.Font = Enum.Font.Gotham
    subLabel.Parent = titleBg
    
    -- Кнопка: Автододж
    local dodgeBtn = Instance.new("TextButton")
    dodgeBtn.Size = UDim2.new(0.85, 0, 0, 45)
    dodgeBtn.Position = UDim2.new(0.075, 0, 0.22, 0)
    dodgeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    dodgeBtn.Text = "🔄 Автододж: ВКЛ"
    dodgeBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    dodgeBtn.TextScaled = true
    dodgeBtn.Font = Enum.Font.GothamBold
    dodgeBtn.BorderSizePixel = 0
    dodgeBtn.Parent = frame
    
    local btnCorners1 = Instance.new("UICorner")
    btnCorners1.CornerRadius = UDim.new(0, 12)
    btnCorners1.Parent = dodgeBtn
    
    dodgeBtn.MouseButton1Click:Connect(function()
        Settings.AutoDodge = not Settings.AutoDodge
        dodgeBtn.Text = Settings.AutoDodge and "🔄 Автододж: ВКЛ" or "🔄 Автододж: ВЫКЛ"
        dodgeBtn.TextColor3 = Settings.AutoDodge and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 50, 50)
    end)
    
    -- Кнопка: Автоугадывание
    local guessBtn = Instance.new("TextButton")
    guessBtn.Size = UDim2.new(0.85, 0, 0, 45)
    guessBtn.Position = UDim2.new(0.075, 0, 0.40, 0)
    guessBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    guessBtn.Text = "🎯 Автоугадывание: ВКЛ"
    guessBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    guessBtn.TextScaled = true
    guessBtn.Font = Enum.Font.GothamBold
    guessBtn.BorderSizePixel = 0
    guessBtn.Parent = frame
    
    local btnCorners2 = Instance.new("UICorner")
    btnCorners2.CornerRadius = UDim.new(0, 12)
    btnCorners2.Parent = guessBtn
    
    guessBtn.MouseButton1Click:Connect(function()
        Settings.AutoGuess = not Settings.AutoGuess
        guessBtn.Text = Settings.AutoGuess and "🎯 Автоугадывание: ВКЛ" or "🎯 Автоугадывание: ВЫКЛ"
        guessBtn.TextColor3 = Settings.AutoGuess and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 50, 50)
    end)
    
    -- Кнопка: ESP
    local espBtn = Instance.new("TextButton")
    espBtn.Size = UDim2.new(0.85, 0, 0, 45)
    espBtn.Position = UDim2.new(0.075, 0, 0.58, 0)
    espBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    espBtn.Text = "👁️ ESP: ВКЛ"
    espBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    espBtn.TextScaled = true
    espBtn.Font = Enum.Font.GothamBold
    espBtn.BorderSizePixel = 0
    espBtn.Parent = frame
    
    local btnCorners3 = Instance.new("UICorner")
    btnCorners3.CornerRadius = UDim.new(0, 12)
    btnCorners3.Parent = espBtn
    
    espBtn.MouseButton1Click:Connect(function()
        Settings.ShowESP = not Settings.ShowESP
        espBtn.Text = Settings.ShowESP and "👁️ ESP: ВКЛ" or "👁️ ESP: ВЫКЛ"
        espBtn.TextColor3 = Settings.ShowESP and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 50, 50)
        if Settings.ShowESP then
            CreateESP()
        else
            for _, obj in pairs(espObjects) do
                if obj and obj.Parent then
                    pcall(function()
                        obj:Destroy()
                    end)
                end
            end
            espObjects = {}
        end
    end)
    
    -- Кнопка: Угадать сейчас
    local guessNowBtn = Instance.new("TextButton")
    guessNowBtn.Size = UDim2.new(0.85, 0, 0, 45)
    guessNowBtn.Position = UDim2.new(0.075, 0, 0.76, 0)
    guessNowBtn.BackgroundColor3 = Color3.fromRGB(200, 30, 30)
    guessNowBtn.Text = "🔴 УГАДАТЬ СЕЙЧАС"
    guessNowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    guessNowBtn.TextScaled = true
    guessNowBtn.Font = Enum.Font.GothamBold
    guessNowBtn.BorderSizePixel = 0
    guessNowBtn.Parent = frame
    
    local btnCorners4 = Instance.new("UICorner")
    btnCorners4.CornerRadius = UDim.new(0, 12)
    btnCorners4.Parent = guessNowBtn
    
    guessNowBtn.MouseButton1Click:Connect(function()
        GuessWho()
    end)
    
    -- Футер с автором
    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, 0, 0, 25)
    footer.Position = UDim2.new(0, 0, 1, -25)
    footer.BackgroundTransparency = 1
    footer.Text = "© dexst3rmorgan | For Delta Executor"
    footer.TextColor3 = Color3.fromRGB(150, 150, 150)
    footer.TextScaled = true
    footer.Font = Enum.Font.Gotham
    footer.Parent = frame
    
    -- Анимация появления
    frame.BackgroundTransparency = 1
    local tween = TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
        BackgroundTransparency = 0.1
    })
    tween:Play()
    
    print("[GUI] Меню создано!")
end

-- ===== ПЕРЕКЛЮЧЕНИЕ МЕНЮ ПО ТАПУ =====
local menuVisible = true
UserInputService.TouchTap:Connect(function()
    if gui then
        menuVisible = not menuVisible
        gui.Enabled = menuVisible
        pcall(function()
            game:GetService("VibrationService"):Vibrate(30)
        end)
    end
end)

-- ===== ГЛАВНЫЙ ЦИКЛ (ОПТИМИЗИРОВАН ДЛЯ DELTA) =====
RunService.RenderStepped:Connect(function()
    pcall(function()
        if Settings.AutoDodge then
            Dodge()
        end
        if Settings.AutoGuess then
            CheckSlap()
        end
    end)
end)

-- ===== ОБНОВЛЕНИЕ ESP =====
Players.PlayerAdded:Connect(function()
    task.wait(1)
    if Settings.ShowESP then
        CreateESP()
    end
end)

Players.PlayerRemoving:Connect(function()
    task.wait(0.5)
    if Settings.ShowESP then
        CreateESP()
    end
end)

-- ===== ЗАПУСК СКРИПТА =====
task.wait(2)
CreateGUI()
if Settings.ShowESP then
    CreateESP()
end

print("========================================")
print("  🥊 СКРИПТ 'НАЙДИ КТО УДАРИЛ' v2.0")
print("  🔥 АВТОР: dexst3rmorgan")
print("  📱 ДЛЯ: Delta Executor")
print("========================================")
print("  ✅ Автододж - ВКЛ")
print("  ✅ Автоугадывание - ВКЛ")
print("  ✅ ESP - ВКЛ")
print("========================================")
print("  📌 Тап по экрану - скрыть/показать меню")
print("========================================")
