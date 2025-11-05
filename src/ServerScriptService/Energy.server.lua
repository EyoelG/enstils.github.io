local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Signals = require(ReplicatedStorage.Shared.Signals)

local depositRemote = Signals[Config.Network.RemoteNames.Deposit]
local stealRemote = Signals[Config.Network.RemoteNames.Steal]
local carryRemote = Signals[Config.Network.RemoteNames.CarryUpdate]
local broadcastRemote = Signals[Config.Network.RemoteNames.Broadcast]

if not (depositRemote and stealRemote and carryRemote and broadcastRemote) then
    error("Energy system remotes are missing")
end

local ROT_TICK = Config.Rot.FarmZoneTick
local FARM_CAP = Config.Rot.FarmCap
local STEAL_PERCENT = Config.Rot.StealPercent
local DEATH_DROP = Config.Rot.DeathDropPercent
local BIG_STEAL = Config.Rot.BigStealThreshold
local BROADCAST_THROTTLE = Config.Rot.BroadcastThrottle

local lastBroadcast = 0

local function getCarry(player)
    return player:GetAttribute(Config.Attributes.Carry) or 0
end

local function setCarry(player, value)
    player:SetAttribute(Config.Attributes.Carry, math.clamp(value, 0, FARM_CAP))
    carryRemote:FireClient(player, player:GetAttribute(Config.Attributes.Carry))
end

local function addCarry(player, amount)
    local current = getCarry(player)
    local newCarry = math.clamp(current + amount, 0, FARM_CAP)
    setCarry(player, newCarry)
    return newCarry - current
end

local function getFactionConfig(player)
    local factionKey = player:GetAttribute(Config.Attributes.Faction)
    return Config.Factions[factionKey]
end

local function broadcast(payload)
    local now = os.clock()
    if now - lastBroadcast < BROADCAST_THROTTLE then
        return
    end

    lastBroadcast = now
    broadcastRemote:FireAllClients(payload)
end

local function getCharacterRoot(player)
    local character = player.Character
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
end

local function isInside(part, point)
    local size = part.Size * 0.5
    local relative = part.CFrame:PointToObjectSpace(point)
    return math.abs(relative.X) <= size.X and math.abs(relative.Y) <= size.Y and math.abs(relative.Z) <= size.Z
end

local function handleFarmTick(dt)
    local farmZone = Workspace:FindFirstChild("FarmZone")
    if not farmZone or not farmZone:IsA("BasePart") then
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        local root = getCharacterRoot(player)
        if root and isInside(farmZone, root.Position) then
            addCarry(player, ROT_TICK * dt)
        end
    end
end

RunService.Heartbeat:Connect(handleFarmTick)

local function handleDeposit(player)
    local factionConfig = getFactionConfig(player)
    if not factionConfig then
        return
    end

    local basePart = Workspace:FindFirstChild(factionConfig.BaseName)
    local root = getCharacterRoot(player)

    if not basePart or not basePart:IsA("BasePart") or not root then
        return
    end

    if (root.Position - basePart.Position).Magnitude > Config.Rot.DepositRadius then
        return
    end

    local carry = getCarry(player)
    if carry <= 0 then
        return
    end

    setCarry(player, 0)

    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        local banked = leaderstats:FindFirstChild(Config.Leaderstats.BankedRot)
        if banked then
            banked.Value += math.floor(carry)
        end
    end

    broadcast({
        Type = "deposit",
        Player = player.Name,
        Amount = carry,
        Faction = factionConfig.DisplayName,
    })
end

depositRemote.OnServerEvent:Connect(handleDeposit)

local function createPickup(position, amount)
    local part = Instance.new("Part")
    part.Name = "RotPickup"
    part.Shape = Enum.PartType.Ball
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 143, 255)
    part.Size = Vector3.new(2, 2, 2)
    part.CFrame = CFrame.new(position)
    part.Anchored = false
    part.CanCollide = false
    part.Parent = Workspace

    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Velocity = Vector3.new(0, 15, 0)
    bodyVelocity.MaxForce = Vector3.new(1e4, 1e4, 1e4)
    bodyVelocity.Parent = part

    local pickupId = HttpService:GenerateGUID(false)
    part:SetAttribute("RotAmount", amount)
    part:SetAttribute("PickupId", pickupId)

    Debris:AddItem(part, 10)

    return part
end

local function applySteal(stealer, victim)
    if stealer == victim then
        return
    end

    local victimCarry = getCarry(victim)
    if victimCarry <= 0 then
        return
    end

    local factionConfig = getFactionConfig(stealer)
    local stealBonus = 0
    if factionConfig then
        stealBonus = factionConfig.StealBonus or 0
    end

    local amount = math.floor(victimCarry * (STEAL_PERCENT + stealBonus))
    if amount <= 0 then
        return
    end

    setCarry(victim, victimCarry - amount)
    addCarry(stealer, amount)

    local victimStats = victim:FindFirstChild("leaderstats")
    if victimStats then
        local steals = victimStats:FindFirstChild(Config.Leaderstats.Steals)
        if steals then
            steals.Value = math.max(0, steals.Value - 1)
        end
    end

    local stealerStats = stealer:FindFirstChild("leaderstats")
    if stealerStats then
        local steals = stealerStats:FindFirstChild(Config.Leaderstats.Steals)
        if steals then
            steals.Value += 1
        end
    end

    if amount >= BIG_STEAL then
        broadcast({
            Type = "bigSteal",
            Player = stealer.Name,
            Victim = victim.Name,
            Amount = amount,
        })
    end
end

stealRemote.OnServerEvent:Connect(function(player, target)
    if typeof(target) ~= "Instance" or not target:IsA("Player") then
        return
    end

    local root = getCharacterRoot(player)
    local targetRoot = getCharacterRoot(target)
    if not root or not targetRoot then
        return
    end

    if (root.Position - targetRoot.Position).Magnitude > 15 then
        return
    end

    applySteal(player, target)
end)

local function setupCharacter(character)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    humanoid.Died:Connect(function()
        local player = Players:GetPlayerFromCharacter(character)
        if not player then
            return
        end

        local carry = getCarry(player)
        if carry <= 0 then
            return
        end

        setCarry(player, 0)

        local root = getCharacterRoot(player)
        if not root then
            return
        end

        createPickup(root.Position, carry * DEATH_DROP)
    end)
end

local function onPlayerAdded(player)
    player.CharacterAdded:Connect(setupCharacter)
    local character = player.Character
    if character then
        setupCharacter(character)
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)

return {}
