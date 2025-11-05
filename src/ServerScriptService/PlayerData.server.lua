local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local playerStore = DataStoreService:GetDataStore("RaidTheBrainrot_PlayerData")

local PlayerData = {}
local factionOrder = {}
for name in pairs(Config.Factions) do
    table.insert(factionOrder, name)
end

table.sort(factionOrder)

local factionIndex = 1

local function getNextFaction()
    local faction = factionOrder[factionIndex]
    factionIndex += 1
    if factionIndex > #factionOrder then
        factionIndex = 1
    end
    return faction
end

local function createLeaderstats(player, data)
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"

    local banked = Instance.new("IntValue")
    banked.Name = Config.Leaderstats.BankedRot
    banked.Value = data.BankedRot
    banked.Parent = leaderstats

    local steals = Instance.new("IntValue")
    steals.Name = Config.Leaderstats.Steals
    steals.Value = data.Steals
    steals.Parent = leaderstats

    leaderstats.Parent = player
end

local function loadPlayerData(userId)
    local key = tostring(userId)
    local success, data = pcall(function()
        return playerStore:GetAsync(key)
    end)

    if success and type(data) == "table" then
        return data
    end

    return {
        BankedRot = 0,
        Steals = 0,
        Faction = getNextFaction(),
    }
end

local function savePlayerData(userId, data)
    local key = tostring(userId)
    pcall(function()
        playerStore:SetAsync(key, data)
    end)
end

local function setupPlayer(player)
    local data = loadPlayerData(player.UserId)

    player:SetAttribute(Config.Attributes.Carry, 0)
    player:SetAttribute(Config.Attributes.Faction, data.Faction)

    createLeaderstats(player, data)

    PlayerData[player] = data
end

local function teardownPlayer(player)
    local data = PlayerData[player]
    if not data then
        return
    end

    local banked = player:FindFirstChild("leaderstats")
    if banked then
        local bankedValue = banked:FindFirstChild(Config.Leaderstats.BankedRot)
        if bankedValue then
            data.BankedRot = bankedValue.Value
        end

        local stealsValue = banked:FindFirstChild(Config.Leaderstats.Steals)
        if stealsValue then
            data.Steals = stealsValue.Value
        end
    end

    savePlayerData(player.UserId, data)
    PlayerData[player] = nil
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(teardownPlayer)

return PlayerData
