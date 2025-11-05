local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Signals = require(ReplicatedStorage.Shared.Signals)

local abilityCooldowns = {}

local trendAbilities = {}
for _, faction in pairs(Config.Factions) do
    trendAbilities[faction.Ability] = true
end

local abilityKeys = {}
for ability in pairs(trendAbilities) do
    table.insert(abilityKeys, ability)
end

table.sort(abilityKeys)

local function getUtcDayIndex()
    local utc = os.date("!*t")
    return utc.yday
end

local function getTrendAbility()
    if #abilityKeys == 0 then
        return nil
    end

    local dayIndex = getUtcDayIndex()
    local slot = (dayIndex - 1) % #abilityKeys + 1
    return abilityKeys[slot]
end

local function applyTrendAttributes()
    local active = getTrendAbility()
    ReplicatedStorage:SetAttribute(Config.Attributes.Trend, active or "")
end

applyTrendAttributes()

RunService.Stepped:Connect(function()
    applyTrendAttributes()
end)

local function getAbilityModifiers(abilityName)
    local active = ReplicatedStorage:GetAttribute(Config.Attributes.Trend)
    if active ~= abilityName then
        return {}
    end

    return Config.TrendBuff.Buffs[abilityName] or {}
end

local function getPlayerFactionAbility(player)
    local factionKey = player:GetAttribute(Config.Attributes.Faction)
    if not factionKey then
        return nil
    end

    local faction = Config.Factions[factionKey]
    return faction and faction.Ability or nil
end

local function canUseAbility(player, abilityName)
    abilityCooldowns[player] = abilityCooldowns[player] or {}
    local entry = abilityCooldowns[player][abilityName]
    if not entry then
        return true
    end

    return os.clock() >= entry
end

local function setCooldown(player, abilityName, cooldown)
    abilityCooldowns[player] = abilityCooldowns[player] or {}
    abilityCooldowns[player][abilityName] = os.clock() + cooldown
end

local function getCarry(player)
    return player:GetAttribute(Config.Attributes.Carry) or 0
end

local function setCarry(player, value)
    player:SetAttribute(Config.Attributes.Carry, math.max(0, value))
    local remote = Signals[Config.Network.RemoteNames.CarryUpdate]
    if remote then
        remote:FireClient(player, player:GetAttribute(Config.Attributes.Carry))
    end
end

local AbilityHandlers = {}

AbilityHandlers.SpeedDash = {
    Cooldown = 10,
    Duration = 2.5,
    Execute = function(player, modifiers)
        local character = player.Character
        if not character then
            return
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            return
        end

        local baseSpeed = humanoid.WalkSpeed
        local boost = 12
        if modifiers.CooldownMultiplier then
            boost *= 1 / modifiers.CooldownMultiplier
        end

        humanoid.WalkSpeed = baseSpeed + boost
        task.delay(AbilityHandlers.SpeedDash.Duration, function()
            if humanoid.Parent then
                humanoid.WalkSpeed = baseSpeed
            end
        end)
    end,
}

AbilityHandlers.ShockBlast = {
    Cooldown = 14,
    Execute = function(player, modifiers)
        local character = player.Character
        if not character then
            return
        end

        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end

        local radius = 15
        local stealPercent = Config.Rot.StealPercent
        if modifiers.StealMultiplier then
            stealPercent *= modifiers.StealMultiplier
        end

        for _, otherPlayer in ipairs(Players:GetPlayers()) do
            if otherPlayer ~= player then
                local otherRoot = otherPlayer.Character and otherPlayer.Character:FindFirstChild("HumanoidRootPart")
                if otherRoot then
                    local distance = (otherRoot.Position - root.Position).Magnitude
                    if distance <= radius then
                        local carry = getCarry(otherPlayer)
                        if carry > 0 then
                            local amount = math.floor(carry * stealPercent)
                            if amount > 0 then
                                setCarry(otherPlayer, carry - amount)
                                setCarry(player, getCarry(player) + amount)
                            end
                        end

                        local humanoid = otherPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                            humanoid:TakeDamage(5)
                        end
                    end
                end
            end
        end
    end,
}

AbilityHandlers.CaffeineRush = {
    Cooldown = 12,
    Duration = 4,
    Execute = function(player, modifiers)
        local character = player.Character
        if not character then
            return
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            return
        end

        local baseSpeed = humanoid.WalkSpeed
        local baseJump = humanoid.JumpPower
        local multiplier = 1.35
        if modifiers.DurationBonus then
            multiplier += 0.1
        end

        humanoid.WalkSpeed = baseSpeed * multiplier
        humanoid.JumpPower = baseJump * multiplier

        task.delay(AbilityHandlers.CaffeineRush.Duration, function()
            if humanoid.Parent then
                humanoid.WalkSpeed = baseSpeed
                humanoid.JumpPower = baseJump
            end
        end)
    end,
}

Signals[Config.Network.RemoteNames.Ability].OnServerEvent:Connect(function(player)
    local abilityName = getPlayerFactionAbility(player)
    if not abilityName then
        return
    end

    local handler = AbilityHandlers[abilityName]
    if not handler then
        return
    end

    if not canUseAbility(player, abilityName) then
        return
    end

    local modifiers = getAbilityModifiers(abilityName)
    handler.Execute(player, modifiers)

    local cooldown = handler.Cooldown
    if modifiers.CooldownMultiplier then
        cooldown *= modifiers.CooldownMultiplier
    end

    setCooldown(player, abilityName, cooldown)
end)

Players.PlayerRemoving:Connect(function(player)
    abilityCooldowns[player] = nil
end)

return AbilityHandlers
