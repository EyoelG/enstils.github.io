local Config = {}

Config.Rot = {
    FarmZoneTick = 2,
    FarmCap = 120,
    DepositRadius = 10,
    StealPercent = 0.30,
    DeathDropPercent = 0.50,
    BigStealThreshold = 60,
    BroadcastThrottle = 3,
}

Config.Factions = {
    Tralalero = {
        DisplayName = "Tralalero Clan",
        Ability = "SpeedDash",
        CarryBonus = 0.05,
        BaseName = "TralaleroBase",
    },
    Bombardiro = {
        DisplayName = "Bombardiro Force",
        Ability = "ShockBlast",
        StealBonus = 0.10,
        BaseName = "BombardiroBase",
    },
    Cappuccina = {
        DisplayName = "Cappuccina Crew",
        Ability = "CaffeineRush",
        MobilityBonus = 0.15,
        BaseName = "CappuccinaBase",
    },
}

Config.TrendBuff = {
    RotationSeconds = 24 * 60 * 60,
    Buffs = {
        SpeedDash = {
            CooldownMultiplier = 0.85,
        },
        ShockBlast = {
            StealMultiplier = 1.15,
        },
        CaffeineRush = {
            DurationBonus = 1.25,
        },
    },
}

Config.Network = {
    RemoteNames = {
        Ability = "AbilityIntent",
        Steal = "StealIntent",
        Deposit = "DepositIntent",
        Broadcast = "BroadcastSignal",
        CarryUpdate = "CarryUpdate",
    },
}

Config.Attributes = {
    Carry = "Carry",
    Faction = "Faction",
    Trend = "ActiveTrend",
}

Config.Leaderstats = {
    BankedRot = "BankedRot",
    Steals = "Steals",
}

return Config
