Config = Config or {}

Config.Locale = Config.Locale or GetConvar('esx:locale', 'es')
Config.Keybind = 'F12'
Config.VehicleDataFile = 'data/vehicles.json'

Config.DeveloperID = 'discord:819080793447333918'

Config.HighPermissions = Config.HighPermissions or {
    'admin',
    'superadmin',
    'mod'
}

Config.UploadMethod = 'discord'
Config.Fields = {
    ['discord'] = 'files[]',
    ['fivemanage'] = 'image'
}

Config.Logs = {
    ['Acciones'] = '',
    ['Reportes'] = '',
    ['Seguridad'] = '',
    ['IPBans'] = '',
    ['Screenshots'] = '',
    ['Economia'] = '',
    ['Vehiculos'] = '',
    ['Moderacion'] = '',
}

Config.Audit = {
    MaxEntries = 200,
    DisplayLimit = 50,
}

Config.Duty = {
    ShowTag = true,
    TagText = '[STAFF]',
    LogActionsOnlyOnDuty = false,
}

Config.QuickTeleports = {
    { label = 'Garaje Central', icon = 'square-parking', coords = { x = 215.76, y = -810.8, z = 30.73 } },
    { label = 'Comisaría MRPD', icon = 'building-shield', coords = { x = 425.1, y = -979.5, z = 30.7 } },
    { label = 'Hospital Pillbox', icon = 'hospital', coords = { x = 294.6, y = -584.0, z = 43.1 } },
    { label = 'Aeropuerto LSIA', icon = 'plane', coords = { x = -1034.6, y = -2735.8, z = 13.8 } },
    { label = 'Puerto de LS', icon = 'ship', coords = { x = 761.4, y = -2990.5, z = 5.8 } },
    { label = 'Sandy Shores', icon = 'tree', coords = { x = 1853.5, y = 3686.0, z = 34.2 } },
    { label = 'Paleto Bay', icon = 'mountain-sun', coords = { x = -113.8, y = 6461.3, z = 31.4 } },
    { label = 'Prisión Bolingbroke', icon = 'ban', coords = { x = 1855.3, y = 2585.7, z = 45.7 } },
    { label = 'Montaña Chiliad', icon = 'mountain', coords = { x = 502.8, y = 5589.9, z = 793.4 } },
}

Config.DoubleConfirm = {
    Wipe = true,
    BanPerm = true,
    CK = true,
    EmergencyKick = true,
}

Config.Announce = {
    ChatResource = 'ari_okokChat', -- nombre exacto del recurso en resources/
    UseOkokChat = true,            -- usa exports de ari_okokChat (tema server-msg)
    NuiOverlay = true,             -- banner cyberpunk además del chat
    ChatLabel = 'SERVIDOR',
    NuiTitle = 'TRANSMISIÓN DEL SISTEMA',
    Duration = 9000,
}

Config.UI = {
    CyberpunkEnabled = true,
    CyberpunkMenu = true,       -- menú, diálogos y notificaciones 100% NUI propio
    UseOxLibFallback = false,   -- true = vuelve a ox_lib si algo falla
    PanelPulseOnOpen = true,
    NuiWarnOverlay = true,
    MenuBackdropOpacity = 0.12, -- 0 = sin oscurecer, 0.4 = más oscuro
}