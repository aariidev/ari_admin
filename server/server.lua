local PlayerActionsCache = {}
local reportCooldowns = {}

local function CreateLog(webhookType, title, adminSrc, targetSrc, details, color, imageUrl)
    local webhook = Config.Logs[webhookType]
    if not webhook or webhook == '' then return end

    local embed = {
        title = title,
        color = color or 15158332,
        fields = {},
        footer = { text = 'Ari Admin System | ' .. os.date('%Y-%m-%d %H:%M:%S') },
    }

    if imageUrl and imageUrl ~= '' then embed.image = { url = imageUrl } end

    if adminSrc then
        table.insert(embed.fields, { name = '🛡️ Administrador', value = '**Nombre:** ' .. (GetPlayerName(adminSrc) or 'Consola') .. '\n**ID:** ' .. adminSrc, inline = true })
    end

    if targetSrc then
        table.insert(embed.fields, { name = '🎯 Objetivo', value = '**Nombre:** ' .. (GetPlayerName(targetSrc) or 'Desconocido') .. '\n**ID:** ' .. targetSrc, inline = true })
    end

    if details then
        table.insert(embed.fields, { name = '📝 Detalles', value = details, inline = false })
    end

    PerformHttpRequest(webhook, function() end, 'POST', json.encode({ username = 'Ari Admin Logs', embeds = { embed } }), { ['Content-Type'] = 'application/json' })
end

local function hasPerm(source, perm)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end
    return AriAdmin.HasPerm(xPlayer.getGroup(), perm)
end

lib.callback.register('ari_admin:isDev', function(source)
    for _, id in ipairs(GetPlayerIdentifiers(source)) do
        if id == Config.DeveloperID then return true end
    end
    return false
end)

RegisterNetEvent('ari_admin:server:ipBan', function(targetId, reason)
    local src = source
    local isAri = false
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id == Config.DeveloperID then isAri = true break end
    end

    if isAri then
        local targetIP = GetPlayerEndpoint(targetId)
        local targetLicense = GetPlayerIdentifier(targetId, 0)
        MySQL.insert.await('INSERT INTO ari_ip_bans (ip, license, admin, reason) VALUES (?, ?, ?, ?)', { targetIP, targetLicense, GetPlayerName(src), reason })
        CreateLog('IPBans', '🚫 BANEO POR IP APLICADO', src, targetId, '**IP:** ' .. targetIP .. '\n**Razón:** ' .. reason, 15548997)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'IP_BAN', GetPlayerName(targetId), reason) end
        DropPlayer(targetId, 'Has sido vetado permanentemente por IP del servidor. Razón: ' .. reason)
    end
end)

RegisterNetEvent('ari_admin:server:emergencyKick', function()
    local src = source
    local isAri = false
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id == Config.DeveloperID then isAri = true break end
    end

    if isAri then
        CreateLog('Seguridad', '⚠️ PROTOCOLO DE EMERGENCIA ACTIVADO', src, nil, 'Ari ha expulsado a todos los jugadores del servidor.', 15548997)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'EMERGENCY_KICK', nil, nil) end
        for _, xPlayer in pairs(ESX.GetExtendedPlayers()) do
            if xPlayer.source ~= src then
                DropPlayer(xPlayer.source, 'Servidor en mantenimiento de emergencia (Iniciado por Desarrollador)')
            end
        end
    end
end)

AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    local src = source
    local playerIP = GetPlayerEndpoint(src)
    deferrals.defer()
    Wait(0)
    local result = MySQL.single.await('SELECT * FROM ari_ip_bans WHERE ip = ?', { playerIP })
    if result then
        deferrals.done('Tu IP está baneada permanentemente de este servidor. Razón: ' .. result.reason)
    else
        deferrals.done()
    end
end)

local function completeReport(src, tipo, mensaje, imageUrl)
    reportCooldowns[src] = GetGameTimer()

    MySQL.insert('INSERT INTO ari_reports (player, name, type, message, photo) VALUES (?, ?, ?, ?, ?)', { src, GetPlayerName(src), tipo, mensaje, imageUrl }, function()
        for _, xPlayer in pairs(ESX.GetExtendedPlayers()) do
            if AriAdmin.IsAdmin(xPlayer.source) then
                TriggerClientEvent('ox_lib:notify', xPlayer.source, { title = 'NUEVO REPORTE', description = '[' .. tipo .. '] de ' .. GetPlayerName(src), type = 'info' })
            end
        end
        CreateLog('Reportes', '📩 Nuevo Reporte', nil, src, '**Tipo:** ' .. tipo .. '\n**Mensaje:** ' .. mensaje, 3447003, imageUrl)
        TriggerClientEvent('ox_lib:notify', src, { title = 'Reporte Enviado', description = 'Los administradores han sido notificados.', type = 'success' })
    end)
end

RegisterNetEvent('ari_admin:server:initReport', function(tipo, mensaje)
    local src = source
    if reportCooldowns[src] and (GetGameTimer() - reportCooldowns[src] < 30000) then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Por favor, espera antes de enviar otro reporte.' })
        return
    end

    local webhookUpload = Config.Logs['Screenshots']
    if webhookUpload and webhookUpload ~= '' then
        TriggerClientEvent('ari_admin:client:requestPhoto', src, webhookUpload, tipo, mensaje)
    else
        completeReport(src, tipo, mensaje, nil)
    end
end)

RegisterNetEvent('ari_admin:server:completeReport', function(tipo, mensaje, imageUrl)
    completeReport(source, tipo, mensaje, imageUrl)
end)

lib.callback.register('ari_admin:getReports', function(source)
    if not AriAdmin.IsAdmin(source) then return {} end
    return MySQL.query.await('SELECT * FROM ari_reports ORDER BY id DESC LIMIT 30') or {}
end)

RegisterNetEvent('ari_admin:server:manageReport', function(reportId, action)
    local src = source
    if not AriAdmin.IsAdmin(src) then return end

    local report = MySQL.single.await('SELECT * FROM ari_reports WHERE id = ?', { reportId })
    if not report then return end

    if action == 'accept' then
        MySQL.update('UPDATE ari_reports SET status = ?, assigned = ? WHERE id = ?', { 'En atención', GetPlayerName(src), reportId })
        TriggerClientEvent('ox_lib:notify', tonumber(report.player), { title = 'Reporte Atendido', description = GetPlayerName(src) .. ' está revisando tu reporte.', type = 'success' })
        CreateLog('Reportes', '✅ Reporte Aceptado', src, report.player, '**Reporte ID:** ' .. reportId, 5763719)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'REPORT_ACCEPT', report.name, 'ID ' .. reportId) end
    elseif action == 'in_progress' then
        MySQL.update('UPDATE ari_reports SET status = ?, assigned = ? WHERE id = ?', { 'En curso', GetPlayerName(src), reportId })
        TriggerClientEvent('ox_lib:notify', tonumber(report.player), { title = 'Reporte en curso', description = GetPlayerName(src) .. ' está atendiendo tu reporte.', type = 'inform' })
        CreateLog('Reportes', '⏳ Reporte En Curso', src, report.player, '**Reporte ID:** ' .. reportId, 16753920)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'REPORT_IN_PROGRESS', report.name, 'ID ' .. reportId) end
    elseif action == 'delete' then
        MySQL.query('DELETE FROM ari_reports WHERE id = ?', { reportId })
        CreateLog('Reportes', '🗑️ Reporte Borrado', src, report.player, '**Reporte ID:** ' .. reportId, 15548997)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'REPORT_DELETE', report.name, 'ID ' .. reportId) end
    end
end)

RegisterNetEvent('ari_admin:server:bring', function(target)
    local src = source
    if not hasPerm(src, 'CanTeleport') then return end
    local adminPed, targetPed = GetPlayerPed(src), GetPlayerPed(target)
    PlayerActionsCache[target] = { coords = GetEntityCoords(targetPed), heading = GetEntityHeading(targetPed) }
    SetEntityCoords(targetPed, GetEntityCoords(adminPed))
    CreateLog('Acciones', '🧲 Bring', src, target, 'El administrador trajo al jugador.', 3447003)
    if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'BRING', GetPlayerName(target), nil) end
end)

RegisterNetEvent('ari_admin:server:goto', function(target)
    local src = source
    if not hasPerm(src, 'CanTeleport') then return end
    SetEntityCoords(GetPlayerPed(src), GetEntityCoords(GetPlayerPed(target)))
    CreateLog('Acciones', '🚀 Goto', src, target, 'El administrador se teletransportó al jugador.', 3447003)
    if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'GOTO', GetPlayerName(target), nil) end
end)

RegisterNetEvent('ari_admin:server:previusloc', function(target)
    local src = source
    if not hasPerm(src, 'CanTeleport') then return end
    if PlayerActionsCache[target] then
        SetEntityCoords(GetPlayerPed(target), PlayerActionsCache[target].coords.x, PlayerActionsCache[target].coords.y, PlayerActionsCache[target].coords.z)
        SetEntityHeading(GetPlayerPed(target), PlayerActionsCache[target].heading)
        PlayerActionsCache[target] = nil
        CreateLog('Acciones', '🔙 Return', src, target, 'Jugador devuelto a su posición anterior.', 3447003)
    end
end)

RegisterNetEvent('ari_admin:server:freeze', function(target)
    local src = source
    if not hasPerm(src, 'CanFreeze') then return end
    if not PlayerActionsCache[target] then PlayerActionsCache[target] = { freeze = true } else PlayerActionsCache[target].freeze = not PlayerActionsCache[target].freeze end
    FreezeEntityPosition(GetPlayerPed(target), PlayerActionsCache[target].freeze)
    CreateLog('Acciones', PlayerActionsCache[target].freeze and '❄️ Congelado' or '🔥 Descongelado', src, target, 'Estado de congelación modificado.', 3447003)
end)

RegisterNetEvent('ari_admin:server:reviveTarget', function(target)
    local src = source
    if not hasPerm(src, 'CanRevive') then return end
    TriggerClientEvent('esx_ambulancejob:revive', target)
    TriggerClientEvent('esx_basicneeds:healPlayer', target)
    CreateLog('Acciones', '❤️ Revivir / Curar', src, target, 'Jugador revivido y curado.', 5763719)
    if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'REVIVE', GetPlayerName(target), nil) end
end)

RegisterNetEvent('ari_admin:server:giveItem', function(target, item)
    local src = source
    if not hasPerm(src, 'CanGiveItem') then return end
    local xPlayer = ESX.GetPlayerFromId(target)
    if xPlayer then
        xPlayer.addInventoryItem(item, 1)
        CreateLog('Acciones', '📦 Dar Ítem', src, target, 'Ítem: ' .. item, 15158332)
        if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'GIVE_ITEM', GetPlayerName(target), item) end
    end
end)

RegisterNetEvent('ari_admin:server:sendAnnounce', function(message)
    local src = source
    if not hasPerm(src, 'CanAnnounce') then return end
    if not message or tostring(message):match('^%s*$') then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Admin', description = 'El mensaje está vacío', type = 'error' })
    end

    if AriAdmin.Announce and AriAdmin.Announce.Global then
        AriAdmin.Announce.Global(src, message)
    end

    TriggerClientEvent('ox_lib:notify', src, { title = 'Admin', description = 'Anuncio enviado correctamente', type = 'success' })
    CreateLog('Acciones', '📢 Anuncio Global', src, nil, 'Mensaje: ' .. message, 15158332)
    if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'ANNOUNCE', nil, message) end
end)

RegisterNetEvent('ari_admin:server:reviveall', function()
    local src = source
    if not hasPerm(src, 'CanRevive') then return end
    TriggerClientEvent('esx_ambulancejob:revive', -1)
    CreateLog('Acciones', '🏥 Revivir a Todos', src, nil, 'Todo el servidor ha sido revivido.', 5763719)
    if AriAdmin.Audit and AriAdmin.Audit.Log then AriAdmin.Audit.Log(src, 'REVIVE_ALL', nil, nil) end
end)