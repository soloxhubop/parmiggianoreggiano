local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 8)

-- Cache chat channel once
local RBXGeneral
do
    local channels = TextChatService:WaitForChild("TextChannels", 5)
    if channels then
        RBXGeneral = channels:WaitForChild("RBXGeneral", 5)
    end
end

local function spam4CommandsInstant(targetName)
    if not targetName or not RBXGeneral then return end
    task.spawn(function() pcall(RBXGeneral.SendAsync, RBXGeneral, ";balloon " .. targetName) end)
    task.spawn(function() pcall(RBXGeneral.SendAsync, RBXGeneral, ";ragdoll " .. targetName) end)
    task.spawn(function() pcall(RBXGeneral.SendAsync, RBXGeneral, ";rocket " .. targetName) end)
    task.spawn(function() pcall(RBXGeneral.SendAsync, RBXGeneral, ";tiny " .. targetName) end)
end

-- Fast nearest cache
local nearestCache = nil
local lastCacheUpdate = 0

local function updateNearestCache()
    local now = tick()
    if now - lastCacheUpdate < 0.35 then return nearestCache end

    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then nearestCache = nil; return nil end

    local myPos = char.PrimaryPart.Position
    local bestName, bestDist = nil, 9999

    for _, plr in Players:GetPlayers() do
        if plr == LocalPlayer then continue end
        local pchar = plr.Character
        if pchar and pchar.PrimaryPart then
            local dist = (pchar.PrimaryPart.Position - myPos).Magnitude
            if dist < bestDist then
                bestDist = dist
                bestName = plr.Name
            end
        end
    end

    nearestCache = bestName
    lastCacheUpdate = now
    return bestName
end

-- States
local autoDefenseEnabled = false
local antiTpScamEnabled = false
local selectedTarget = nil
local popupConnection = nil
local antiTpConnection = nil

local function startPopupMonitoring()
    if popupConnection then return end
    popupConnection = PlayerGui.DescendantAdded:Connect(function(child)
        if not autoDefenseEnabled then return end
        if not child:IsA("TextLabel") then return end
        if not child.Text then return end
        if not child.Text:lower():find("someone is stealing your", 1, true) then return end
        local target = updateNearestCache()
        if target then spam4CommandsInstant(target) end
    end)
end

local function stopPopupMonitoring()
    if popupConnection then popupConnection:Disconnect(); popupConnection = nil end
end

local function startAntiTpCheck()
    if antiTpConnection then return end
    antiTpConnection = RunService.Stepped:Connect(function()
        if not antiTpScamEnabled then return end
        local char = LocalPlayer.Character
        if not char or not char.PrimaryPart then return end
        local myPos = char.PrimaryPart.Position
        for _, plr in Players:GetPlayers() do
            if plr == LocalPlayer then continue end
            local pchar = plr.Character
            if not pchar or not pchar.PrimaryPart then continue end
            local dist = (pchar.PrimaryPart.Position - myPos).Magnitude
            if dist <= 18 then
                spam4CommandsInstant(plr.Name)
            end
        end
    end)
end

local function stopAntiTpCheck()
    if antiTpConnection then antiTpConnection:Disconnect(); antiTpConnection = nil end
end

-- GUI
local sg = Instance.new("ScreenGui")
sg.Name = "MeloskaHub"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 9999
sg.Parent = CoreGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 240, 0, 360)
mainFrame.Position = UDim2.new(0.5, -120, 0.5, -180)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
mainFrame.BackgroundTransparency = 0.25
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = sg

local uiCorner = Instance.new("UICorner"); uiCorner.CornerRadius = UDim.new(0, 18); uiCorner.Parent = mainFrame
local uiStroke = Instance.new("UIStroke"); uiStroke.Color = Color3.fromRGB(255, 215, 0); uiStroke.Thickness = 2; uiStroke.Transparency = 0.3; uiStroke.Parent = mainFrame

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(80, 60, 0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180,140, 0)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(255,215, 0))
}
gradient.Rotation = 90
gradient.Parent = mainFrame

-- Falling stars
local starsFolder = Instance.new("Folder"); starsFolder.Name = "FallingStars"; starsFolder.Parent = mainFrame

local function createStar()
    local star = Instance.new("ImageLabel")
    star.Size = UDim2.new(0, 10, 0, 10)
    star.BackgroundTransparency = 1
    star.Image = "rbxassetid://6031068426"
    star.ImageColor3 = Color3.fromRGB(255, 235, 150)
    star.ZIndex = 10
    star.Position = UDim2.new(0, math.random(10, 220), 0, -20)
    star.Parent = starsFolder
    local tween = TweenService:Create(star, TweenInfo.new(math.random(3,5), 0, 1), {
        Position = UDim2.new(0, star.Position.X.Offset + math.random(-40,40), 1, 40),
        ImageTransparency = 1,
        Rotation = math.random(-720,720)
    })
    tween:Play()
    tween.Completed:Connect(function() star:Destroy() end)
end

task.spawn(function()
    while sg.Parent do
        if sg.Enabled then createStar() end
        task.wait(math.random(400,900)/1000)
    end
end)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,0,0,45)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Meloska Hub🌌"
titleLabel.TextColor3 = Color3.fromRGB(120,40,200)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.Parent = mainFrame

local titleGlow = Instance.new("UIStroke")
titleGlow.Color = Color3.fromRGB(255,240,150)
titleGlow.Thickness = 1.5
titleGlow.Transparency = 0.4
titleGlow.Parent = titleLabel

local function createToggle(name, posY, initialState, callback)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(0.92, 0, 0, 45)
    container.Position = UDim2.new(0.04, 0, 0, posY)
    container.BackgroundColor3 = Color3.fromRGB(50, 40, 20)
    container.BackgroundTransparency = 0.4
    container.BorderSizePixel = 0
    container.Parent = mainFrame
    
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = container
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.65, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(255, 235, 150)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextWrapped = true
    label.Parent = container
    
    local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 12); pad.Parent = label
    
    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.new(0, 70, 0, 28)
    toggleBtn.Position = UDim2.new(1, -85, 0.5, -14)
    toggleBtn.BackgroundColor3 = initialState and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(120, 100, 40)
    toggleBtn.Text = initialState and "ON" or "OFF"
    toggleBtn.TextColor3 = Color3.new(0.1,0.1,0.1)
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 14
    toggleBtn.Parent = container
    
    local toggleCorner = Instance.new("UICorner"); toggleCorner.CornerRadius = UDim.new(1, 0); toggleCorner.Parent = toggleBtn
    
    local circle = Instance.new("Frame")
    circle.Size = UDim2.new(0, 22, 0, 22)
    circle.Position = initialState and UDim2.new(1, -27, 0.5, -11) or UDim2.new(0, 3, 0.5, -11)
    circle.BackgroundColor3 = Color3.new(1,1,0.8)
    circle.BorderSizePixel = 0
    circle.Parent = toggleBtn
    
    local circleCorner = Instance.new("UICorner"); circleCorner.CornerRadius = UDim.new(1, 0); circleCorner.Parent = circle
    
    toggleBtn.MouseButton1Click:Connect(function()
        initialState = not initialState
        if initialState then
            toggleBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
            toggleBtn.Text = "ON"
            TweenService:Create(circle, TweenInfo.new(0.22), {Position = UDim2.new(1, -27, 0.5, -11)}):Play()
        else
            toggleBtn.BackgroundColor3 = Color3.fromRGB(120, 100, 40)
            toggleBtn.Text = "OFF"
            TweenService:Create(circle, TweenInfo.new(0.22), {Position = UDim2.new(0, 3, 0.5, -11)}):Play()
        end
        callback(initialState)
    end)
end

createToggle("AUTO-DEFENSE", 55, autoDefenseEnabled, function(state)
    autoDefenseEnabled = state
    if state then startPopupMonitoring() else stopPopupMonitoring() end
end)

createToggle("ANTI TP SCAM", 105, antiTpScamEnabled, function(state)
    antiTpScamEnabled = state
    if state then startAntiTpCheck() else stopAntiTpCheck() end
end)

-- Player list
local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.92, 0, 0, 90)
listFrame.Position = UDim2.new(0.04, 0, 0, 160)
listFrame.BackgroundTransparency = 1
listFrame.ScrollBarThickness = 4
listFrame.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 5)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listFrame

local selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(0.92, 0, 0, 24)
selectedLabel.Position = UDim2.new(0.04, 0, 0, 260)
selectedLabel.BackgroundTransparency = 1
selectedLabel.Text = "No player selected"
selectedLabel.TextColor3 = Color3.fromRGB(255, 235, 150)
selectedLabel.Font = Enum.Font.GothamSemibold
selectedLabel.TextSize = 13
selectedLabel.TextWrapped = true
selectedLabel.Parent = mainFrame

local executeBtn = Instance.new("TextButton")
executeBtn.Size = UDim2.new(0.92, 0, 0, 40)
executeBtn.Position = UDim2.new(0.04, 0, 0, 290)
executeBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
executeBtn.Text = "EXECUTE 4×"
executeBtn.TextColor3 = Color3.new(0.1,0.1,0.1)
executeBtn.Font = Enum.Font.GothamBold
executeBtn.TextSize = 16
executeBtn.BackgroundTransparency = 0.3
executeBtn.Visible = false
executeBtn.Parent = mainFrame

local execCorner = Instance.new("UICorner"); execCorner.CornerRadius = UDim.new(0, 12); execCorner.Parent = executeBtn

executeBtn.MouseButton1Click:Connect(function()
    if selectedTarget then spam4CommandsInstant(selectedTarget) end
end)

-- Player list refresh
local function refreshPlayerList()
    for _, child in listFrame:GetChildren() do
        if child:IsA("TextButton") then child:Destroy() end
    end
    
    local count = 0
    for _, plr in Players:GetPlayers() do
        if plr ~= LocalPlayer then
            count += 1
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 30)
            btn.BackgroundColor3 = Color3.fromRGB(80, 60, 20)
            btn.BackgroundTransparency = 0.5
            btn.Text = plr.Name
            btn.TextColor3 = Color3.fromRGB(255, 235, 150)
            btn.Font = Enum.Font.GothamSemibold
            btn.TextSize = 14
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.Parent = listFrame
            
            local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 12); pad.Parent = btn
            local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 9); corner.Parent = btn
            
            btn.MouseButton1Click:Connect(function()
                selectedTarget = plr.Name
                selectedLabel.Text = "Selected: " .. plr.Name
                executeBtn.Visible = true
                for _, b in listFrame:GetChildren() do
                    if b:IsA("TextButton") then
                        b.BackgroundTransparency = (b.Text == plr.Name) and 0.3 or 0.5
                    end
                end
            end)
        end
    end
    listFrame.CanvasSize = UDim2.new(0, 0, 0, count * 35)
end

refreshPlayerList()
Players.PlayerAdded:Connect(refreshPlayerList)
Players.PlayerRemoving:Connect(refreshPlayerList)

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.Insert then
        sg.Enabled = not sg.Enabled
    end
end)

print("Mandi Hub PREMIUM – full UI + instant functions loaded")
