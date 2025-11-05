local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)

local RunService = game:GetService("RunService")

local folder = ReplicatedStorage:FindFirstChild("Signals")
if not folder then
    if RunService:IsServer() then
        folder = Instance.new("Folder")
        folder.Name = "Signals"
        folder.Parent = ReplicatedStorage
    else
        folder = ReplicatedStorage:WaitForChild("Signals")
    end
end

local Signals = {}

for _, name in pairs(Config.Network.RemoteNames) do
    if folder then
        local remote = folder:FindFirstChild(name)
        if not remote and RunService:IsServer() then
            remote = Instance.new("RemoteEvent")
            remote.Name = name
            remote.Parent = folder
        end
        Signals[name] = remote
    end
end

return Signals
