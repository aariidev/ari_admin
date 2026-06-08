--Change perms for each rank
Config = {}
Config.Perms = {
    ["superadmin"] = {
        CanKick = true,
        CanBanTemp = true,
        CanBanPerm = true,
        CanUnban = true,
        CanAddCash = true,
        CanAddBank = true,
        CanGodmode = true,
        CanOpenPlayerInventory = true,
        CanGiveItem = true,
        CanTpWp = true,
        CanTeleport = true,
        CanSpectate = true,
        CanFreeze = true,
        CanSlay = true,
        CanPromote = true,
        CanGiveWeapon = true,
        CanNoClip = true,
        CanSpawnVehicle = true,
        CanAnnounce = true,
        CanSetJob = true,
        CanSetTime = true,
        CanRevive = true,
        CanChangeTime = true,
        CanFreezeTime = true,
        CanChangeWeather = true,
        CanBlackout = true,
        CanFreezeWeather = true,
        CanRestartResource = true,
        CanCK = true
    },
    ["admin"] = {
        CanKick = true,
        CanBanTemp = true,
        CanBanPerm = true,
        CanUnban = true,
        CanAddCash = true,
        CanAddBank = true,
        CanGodmode = true,
        CanOpenPlayerInventory = true,
        CanGiveItem = true,
        CanTpWp = true,
        CanTeleport = true,
        CanSpectate = true,
        CanFreeze = true,
        CanSlay = true,
        CanPromote = true,
        CanGiveWeapon = true,
        CanNoClip = true,
        CanSpawnVehicle = true,
        CanAnnounce = true,
        CanSetJob = true,
        CanSetTime = true,
        CanRevive = true,
        CanChangeTime = true,
        CanFreezeTime = true,
        CanChangeWeather = true,
        CanBlackout = true,
        CanFreezeWeather = true,
        CanRestartResource = true,
        CanCK = true
    },
    ["mod"] = {
        CanKick = true,
        CanBanTemp = true,
        CanBanPerm = false,
        CanUnban = false,
        CanAddCash = false,
        CanAddBank = false,
        CanGodmode = false,
        CanOpenPlayerInventory = true,
        CanGiveItem = false,
        CanTpWp = true,
        CanTeleport = true,
        CanSpectate = true,
        CanFreeze = true,
        CanSlay = true,
        CanPromote = false,
        CanGiveWeapon = false,
        CanNoClip = true,
        CanSpawnVehicle = false,
        CanAnnounce = false,
        CanSetJob = true,
        CanSetTime = false,
        CanRevive = true,
        CanChangeTime = false,
        CanFreezeTime = false,
        CanChangeWeather = false,
        CanBlackout = false,
        CanFreezeWeather = false
    }
}

Config.DynamicWeather = true
Config.StartWeather = 'EXTRASUNNY'
Config.BaseTime = 8
Config.NewWeatherTimer = 10
Config.Blackout = false

Config.AvailableWeatherTypes = {
    'EXTRASUNNY', 'CLEAR', 'CLOUDS', 'SMOG', 'FOGGY',
    'OVERCAST', 'RAIN', 'THUNDER', 'CLEARING',
    'SNOW', 'SNOWLIGHT', 'BLIZZARD', 'SNOW', 'HALLOWEEN'
}