local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Net)

local player = Players.LocalPlayer

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RaidHUD"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local carryFrame = Instance.new("Frame")
carryFrame.Name = "CarryFrame"
carryFrame.Size = UDim2.new(0, 250, 0, 40)
carryFrame.Position = UDim2.new(0, 20, 1, -60)
carryFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
carryFrame.BackgroundTransparency = 0.25
carryFrame.Parent = screenGui

local carryLabel = Instance.new("TextLabel")
carryLabel.Name = "CarryLabel"
carryLabel.Size = UDim2.new(1, -20, 1, 0)
carryLabel.Position = UDim2.new(0, 10, 0, 0)
carryLabel.BackgroundTransparency = 1
carryLabel.Font = Enum.Font.GothamBold
carryLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
carryLabel.TextScaled = true
carryLabel.TextXAlignment = Enum.TextXAlignment.Left
carryLabel.Parent = carryFrame

local broadcastFrame = Instance.new("Frame")
broadcastFrame.Name = "BroadcastFrame"
broadcastFrame.Size = UDim2.new(0, 360, 0, 180)
broadcastFrame.Position = UDim2.new(1, -380, 0, 30)
broadcastFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
broadcastFrame.BackgroundTransparency = 0.2
broadcastFrame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Name = "BroadcastTitle"
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.Text = "GLOBAL FEED"
title.TextColor3 = Color3.fromRGB(255, 215, 0)
title.TextScaled = true
title.Parent = broadcastFrame

local feedList = Instance.new("UIListLayout")
feedList.SortOrder = Enum.SortOrder.LayoutOrder
feedList.Padding = UDim.new(0, 4)
feedList.Parent = broadcastFrame
feedList.FillDirection = Enum.FillDirection.Vertical
feedList.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function updateCarryLabel(value)
    carryLabel.Text = string.format("Carry: %d Rot", math.floor(value + 0.5))
end

updateCarryLabel(player:GetAttribute(Config.Attributes.Carry) or 0)

Net.CarryUpdate:ConnectClient(updateCarryLabel)

local function formatBroadcast(payload)
    if payload.Type == "bigSteal" then
        return string.format("%s YOINKED %d from %s!", payload.Player, payload.Amount, payload.Victim)
    elseif payload.Type == "deposit" then
        return string.format("%s BANKED %d for %s!", payload.Player, payload.Amount, payload.Faction)
    else
        return "Unknown broadcast"
    end
end

local function pushBroadcast(payload)
    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -20, 0, 30)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBold
    text.TextColor3 = Color3.fromRGB(255, 255, 255)
    text.TextScaled = true
    text.TextWrapped = true
    text.Text = formatBroadcast(payload)
    text.Parent = broadcastFrame

    task.delay(6, function()
        if text.Parent then
            text:Destroy()
        end
    end)
end

Net.Broadcast:ConnectClient(pushBroadcast)

RunService.RenderStepped:Connect(function()
    local trend = ReplicatedStorage:GetAttribute(Config.Attributes.Trend)
    if trend then
        screenGui:SetAttribute("ActiveTrend", trend)
    end
end)
