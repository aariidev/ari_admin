ESX = exports.es_extended:getSharedObject()
local itemList, jobList = {}, {}
ari_admin = {}
local ServerStartTime = os.time()

function sendToDiscord(title, color, fields)
    if GetResourceState('ari_logs') == 'started' then
        exports['ari_logs']:SendLog('moderation', title, '', color or 10181046, fields or {})
    else
        print(("^4[AriAdmin] ^0%s"):format(title))
        for _, f in ipairs(fields or {}) do
            print(("  ^3%s^0: %s"):format(f.name, tostring(f.value or '')))
        end
    end
end

local function AdminAudit(src, action, target, details)
    if AriAdmin.Audit and AriAdmin.Audit.Log then
        AriAdmin.Audit.Log(src, action, target, details)
    end
end

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        MySQL.ready(function ()
            MySQL.query('ALTER TABLE bans ADD COLUMN IF NOT EXISTS steam VARCHAR(255) DEFAULT NULL AFTER license;', {}, function() end)
            MySQL.query('SELECT name, label FROM items',{}, function(result)
                itemList = result
            end)


        end)
    end
end)

-- ==========================================
-- SISTEMA DE BANEOS (IP/HWID/DISCORD) Y COLA
-- ==========================================
local connectionQueue = {}
local connectingCount = 0

AddEventHandler('playerDropped', function(reason)
    local src = source
    for i, p in ipairs(connectionQueue) do
        if p == src then
            table.remove(connectionQueue, i)
            break
        end
    end
end)

AddEventHandler("playerConnecting", function(name, setReason, deferrals)
    local player = source
    deferrals.defer()
    Wait(0)
    deferrals.update("🛡️ Obteniendo información de seguridad...")

    local identifiers = GetPlayerIdentifiers(player)
    local steam, license, charLicense, discord
    local ip = GetPlayerEndpoint(player)
    local hwid = GetPlayerToken(player, 0)

    if ip then ip = string.gsub(ip, ":%d+", "") end

    for _, v in ipairs(identifiers) do
        if string.match(v, 'license:') then
            license = v
            charLicense = "char1:" .. string.gsub(v, "license:", "")
        elseif string.match(v, 'steam:') then
            steam = v
        elseif string.match(v, 'discord:') then
            discord = v
        end
    end

    if not license then
        deferrals.done("❌ No se pudo encontrar tu licencia de Rockstar. Abre Steam/Rockstar.")
        return
    end

    local query = 'SELECT * FROM bans WHERE license = ? OR license = ?'
    local params = {license, charLicense}

    if ip then query = query .. ' OR ip = ?'; table.insert(params, ip) end
    if hwid then query = query .. ' OR hwid = ?'; table.insert(params, hwid) end
    if discord then query = query .. ' OR discord = ?'; table.insert(params, discord) end
    if steam then query = query .. ' OR steam = ?'; table.insert(params, steam) end

    MySQL.query(query, params, function(result)
        if result[1] then
            local banData = result[1]
            if banData.time ~= 0 then
                if banData.time < os.time() then
                    Unban(banData.license, "Sistema (Expirado)")
                    deferrals.done()
                    return
                end

                local timeLeft = math.floor((banData.time - os.time()) / 60)
                local timeText = ""
                
                if timeLeft >= 1440 then
                    timeText = math.floor(timeLeft / 1440) .. " días y " .. math.floor((timeLeft % 1440) / 60) .. " horas"
                elseif timeLeft >= 60 then
                    timeText = math.floor(timeLeft / 60) .. " horas y " .. (timeLeft % 60) .. " minutos"
                else
                    timeText = timeLeft .. " minutos"
                end

                local msg = string.format("🛑 ESTÁS BANEADO TEMPORALMENTE 🛑\n\n🔸 Motivo: %s\n⏳ Tiempo restante: %s\n\n💬 Apelaciones en nuestro Discord.", banData.reason, timeText)
                deferrals.done(msg)
            else
                local msg = string.format("🛑 ESTÁS BANEADO PERMANENTEMENTE 🛑\n\n🔸 Motivo: %s\n\n💬 Apelaciones en nuestro Discord.", banData.reason)
                deferrals.done(msg)
            end
            return
        end

        local maxPlayers = GetConvarInt("sv_maxclients", 48)
        table.insert(connectionQueue, player)

        CreateThread(function()
            while true do
                Wait(3000)
                if not GetPlayerEndpoint(player) then return end

                local pos = 0
                for i, p in ipairs(connectionQueue) do
                    if p == player then pos = i break end
                end

                if pos == 0 then return end

                local currentPlayers = #GetPlayers() + connectingCount

                if pos == 1 and currentPlayers < maxPlayers then
                    table.remove(connectionQueue, 1)
                    connectingCount = connectingCount + 1
                    deferrals.done()
                    
                    SetTimeout(20000, function()
                        if connectingCount > 0 then connectingCount = connectingCount - 1 end
                    end)
                    return
                else
                    deferrals.update(("⏳ Servidor lleno. Estás en la posición %d de %d en la cola de espera."):format(pos, #connectionQueue))
                end
            end
        end)
    end)
end)

Ban = function(playerID, time, reason, adminName)
    local steam, identifier, discord
    local ip = GetPlayerEndpoint(playerID)
    local hwid = GetPlayerToken(playerID, 0)
    
    if ip then ip = string.gsub(ip, ":%d+", "") end

    for _, v in ipairs(GetPlayerIdentifiers(playerID)) do
        if string.match(v, 'license:') then identifier = v end
        if string.match(v, 'steam:') then steam = v end
        if string.match(v, 'discord:') then discord = v end
    end

    if not identifier then
        local xPlayer = ESX.GetPlayerFromId(playerID)
        if xPlayer then identifier = xPlayer.getIdentifier() end
    end

    local banTime = time
    if time ~= 0 then banTime = os.time() + (time * 60) end
    
    local playerName = GetPlayerName(playerID)

    MySQL.insert('INSERT INTO bans (license, steam, ip, discord, hwid, name, time, reason) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { identifier, steam, ip, discord, hwid, playerName, banTime, reason },
        function(insertId)
            DropPlayer(playerID, "Has sido baneado. Razón: " .. reason)
            
            local duracion = time == 0 and "Permanente" or time .. " minutos"
            sendToDiscord("Nuevo Baneo", 16711680, {
                { name = 'Administrador', value = adminName or 'Consola', inline = true },
                { name = 'Usuario', value = playerName, inline = true },
                { name = 'Duración', value = duracion, inline = true },
                { name = 'Licencia', value = identifier or 'N/A', inline = true },
                { name = 'Steam', value = steam or 'N/A', inline = true },
                { name = 'Discord', value = discord or 'N/A', inline = true },
                { name = 'IP', value = ip or 'N/A', inline = true },
                { name = 'HWID', value = hwid or 'N/A', inline = true },
                { name = 'Motivo', value = reason, inline = false },
            })
    end)
end

Unban = function(identifier, adminName)
    local ip = string.gsub(identifier, "ip:", "")
    local hwid = string.gsub(identifier, "hwid:", "")

    MySQL.query('DELETE FROM bans WHERE license = ? OR discord = ? OR ip = ? OR hwid = ?', 
    {identifier, identifier, ip, hwid}, function(result)
        if result.affectedRows > 0 then
            sendToDiscord("Usuario Desbaneado", 65280, {
                { name = 'Administrador', value = adminName or 'Sistema / Consola', inline = true },
                { name = 'Identificador', value = identifier, inline = false },
            })
        end
    end)
end

-- ==========================================
-- CALLBACKS DE ESX
-- ==========================================
ESX.RegisterServerCallback("esx_marker:fetchUserRank", function(source, cb)
    local player = ESX.GetPlayerFromId(source)
    if player then
        local playerGroup = player.getGroup()
        if playerGroup then cb(playerGroup) else cb("user") end
    else cb("user") end
end)

ESX.RegisterServerCallback("ari_admin:getServerInfo", function(source, cb)
    local players = GetPlayers()
    local playerList = {}

    for _, playerId in ipairs(players) do
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            table.insert(playerList, {
                id = playerId,
                name = GetPlayerName(playerId),
                ping = GetPlayerPing(playerId),
                job = xPlayer.getJob().label,
                jobGrade = xPlayer.getJob().grade_label
            })
        end
    end

    local resources = {}
    local numResources = 0
    for i = 0, GetNumResources() - 1 do
        local resName = GetResourceByFindIndex(i)
        if resName then
            local state = GetResourceState(resName)
            table.insert(resources, {name = resName, state = state})
            if state == "started" then numResources = numResources + 1 end
        end
    end

    local memory = collectgarbage("count")
    local uptime = os.time() - (ServerStartTime or os.time())

    cb({
        players = playerList,
        totalPlayers = #players,
        maxPlayers = GetConvarInt("sv_maxclients", 48),
        resources = resources,
        activeResources = numResources,
        memory = math.floor(memory),
        uptime = uptime
    })
end)

ESX.RegisterServerCallback("ari_admin:restartResource", function(source, cb, resourceName)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanRestartResource then
        cb(false)
        return
    end

    local result = ExecuteCommand(('restart %s'):format(resourceName))
    cb(result or true)
end)

ESX.RegisterServerCallback("ari_admin:getPlayers", function(source, cb)
    if not AriAdmin.IsAdmin(source) then return cb({}) end
    local data = {}
    local xPlayers = ESX.GetPlayers()

    for i=1, #xPlayers, 1 do
        local xPlayer = ESX.GetPlayerFromId(xPlayers[i])
        local job = xPlayer.getJob()
        data[i] = {
            identifier = xPlayer.getIdentifier(),
            playerid = xPlayers[i],
            group = xPlayer.getGroup(),
            rpname = xPlayer.getName(),
            cash = xPlayer.getMoney(),
            bank = xPlayer.getAccount("bank").money,
            name = GetPlayerName(xPlayers[i]),
            ping = GetPlayerPing(xPlayers[i]),
            job = job.label,
            jobGrade = job.grade_label
        }
    end
    cb(data)
end)

ESX.RegisterServerCallback("ari_admin:getPlayerFullInfo", function(source, cb, targetId)
    local xPlayer = ESX.GetPlayerFromId(targetId)
    if not xPlayer then
        cb(nil)
        return
    end

    local job = xPlayer.getJob()
    cb({
        identifier = xPlayer.getIdentifier(),
        playerid = targetId,
        group = xPlayer.getGroup(),
        name = xPlayer.getName(),
        ping = GetPlayerPing(targetId),
        job = job.label,
        jobGrade = job.grade_label,
        money = xPlayer.getMoney(),
        bank = xPlayer.getAccount("bank").money
    })
end)

ESX.RegisterServerCallback("ari_admin:getItemList", function(source,cb) cb(itemList) end)

ESX.RegisterServerCallback("ari_admin:getBanList", function(source,cb)
    MySQL.query('SELECT * FROM bans',{}, function(result)
        for i=1, #result, 1 do
            if result[i].time ~= 0 then result[i].time = math.floor((result[i].time - os.time()) / 60) end
        end
        cb(result)
    end)
end)

ESX.RegisterServerCallback("ari_admin:getJobs", function(source, cb)
    cb(AriAdmin.Jobs or jobList)
end)

ESX.RegisterServerCallback("ari_admin:getPlayerWarns", function(source, cb, license)
    if not AriAdmin.IsAdmin(source) then return cb({}) end
    MySQL.query('SELECT * FROM admin_warns WHERE license = ? ORDER BY created_at DESC', {license}, function(result)
        cb(result or {})
    end)
end)

ESX.RegisterServerCallback("ari_admin:getAllWarns", function(source, cb)
    MySQL.query('SELECT * FROM admin_warns ORDER BY created_at DESC', {}, function(result)
        cb(result or {})
    end)
end)

ESX.RegisterServerCallback("ari_admin:getPlayerInventory", function(source, cb, targetId)
    local xPlayer = ESX.GetPlayerFromId(targetId)
    if not xPlayer then
        cb(nil)
        return
    end

    local inventory = {}
    for _, item in ipairs(xPlayer.inventory) do
        if item.count > 0 then
            table.insert(inventory, {
                name = item.name,
                count = item.count,
                label = item.label or item.name
            })
        end
    end

    local loadout = {}
    for _, weapon in ipairs(xPlayer.loadout) do
        table.insert(loadout, {
            name = weapon.name,
            label = weapon.label or weapon.name,
            ammo = weapon.ammo or 0
        })
    end

    local money = {
        cash = xPlayer.getMoney(),
        bank = xPlayer.getAccount("bank").money
    }

    cb({
        inventory = inventory,
        loadout = loadout,
        money = money
    })
end)

ESX.RegisterServerCallback("ari_admin:getPlayerVehicles", function(source, cb, identifier)
    MySQL.query('SELECT * FROM owned_vehicles WHERE owner = ?', {identifier}, function(result)
        cb(result or {})
    end)
end)

-- ==========================================
-- FUNCIONES BÁSICAS
-- ==========================================
Kick = function(playerID, reason, adminName)
    local tName = GetPlayerName(playerID)
    DropPlayer(playerID, reason)
    sendToDiscord("Jugador Expulsado", 16711680, {
        { name = 'Administrador', value = adminName or 'Consola', inline = true },
        { name = 'Usuario', value = tName, inline = true },
        { name = 'Motivo', value = reason, inline = false },
    })
end

AddWeapon = function(playerID, selectedWeapon, ammo)
    xPlayer = ESX.GetPlayerFromId(playerID)
    if xPlayer.hasWeapon(selectedWeapon) then
        SetPedAmmo(playerID, selectedWeapon, 50)
        TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = 'Munición añadida al arma', type = 'success'})
    else
        xPlayer.addWeapon(selectedWeapon, ammo)
        TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = 'Has recibido: '..ESX.GetWeaponLabel(selectedWeapon), type = 'success'})
    end
end

AddCash = function(playerID, amount) ESX.GetPlayerFromId(playerID).addMoney(amount) end
AddBank = function(playerID, amount) ESX.GetPlayerFromId(playerID).addAccountMoney("bank", amount) end
AddItem = function(playerID, selectedItem, amount) ESX.GetPlayerFromId(playerID).addInventoryItem(selectedItem, amount) end

Teleport = function(targetId, action)
    local xPlayer, xTarget, sourceMessage, targetMessage
    if source ~= 0 then
        if action == "bring" then
            sourceMessage = "Has traído a un jugador"
            targetMessage = "Has sido teletransportado"
            xPlayer = ESX.GetPlayerFromId(source)
            xTarget = ESX.GetPlayerFromId(targetId)
        elseif action == "goto" then
            targetMessage = "Te has teletransportado"
            xPlayer = ESX.GetPlayerFromId(targetId)
            xTarget = ESX.GetPlayerFromId(source)
        end

        if xTarget then
            local playerCoords = xPlayer.getCoords()
            xTarget.setCoords(playerCoords)
            if sourceMessage then TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = sourceMessage, type = 'success'}) end
            TriggerClientEvent('ox_lib:notify', xTarget.source, {title = 'Admin', description = targetMessage, type = 'info'})
        else
            TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = 'Jugador no conectado', type = 'error'})
        end
    end
end

Error = function(source, message)
    if message == "noPerms" then TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'No tienes permisos', type = 'error'})
    else TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = message, type = 'error'}) end
end

-- ==========================================
-- EVENTOS DEL MENÚ (MEJORADOS CON EMBEDS)
-- ==========================================
RegisterNetEvent('ari_admin:God')
AddEventHandler('ari_admin:God', function()
    local xPlayer = ESX.GetPlayerFromId(source)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanGodmode then
        TriggerClientEvent('ari_admin:God', source)
    else Error(source, "noPerms") end
end)

RegisterNetEvent('ari_admin:FreezePlayer')
AddEventHandler('ari_admin:FreezePlayer', function(targetId, shouldFreeze)
    local xPlayer = ESX.GetPlayerFromId(source)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanFreeze then
        TriggerClientEvent('ari_admin:FreezePlayer', targetId, shouldFreeze)
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:GiveWeapon")
AddEventHandler("ari_admin:GiveWeapon", function(playerID, weapon)
    local xPlayer = ESX.GetPlayerFromId(source)
    local playerGroup = xPlayer.getGroup()
    if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanGiveWeapon then
        AddWeapon(playerID, weapon, 10)
        TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = 'Arma entregada: '..weapon, type = 'success'})
        
        sendToDiscord("Arma Entregada", 16753920, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = GetPlayerName(playerID), inline = true },
            { name = 'Arma', value = weapon, inline = false },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:AddItem")
AddEventHandler("ari_admin:AddItem", function(playerID, selectedItem, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    local playerGroup = xPlayer.getGroup()
    if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanGiveItem then
        AddItem(playerID, selectedItem, amount)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Item entregado: '..amount..'x '..selectedItem, type = 'success'})
        
        sendToDiscord("Ítem Entregado", 16753920, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = GetPlayerName(playerID), inline = true },
            { name = 'Ítem', value = ('%s x%d'):format(selectedItem, amount), inline = false },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:AddCash")
AddEventHandler("ari_admin:AddCash", function (playerID, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    local playerGroup = xPlayer.getGroup()
    if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanAddCash then
        AddCash(playerID, amount)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Dinero entregado: $'..amount, type = 'success'})
        
        sendToDiscord("Dinero Entregado", 65280, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = GetPlayerName(playerID), inline = true },
            { name = 'Cantidad', value = ('$%d (Efectivo)'):format(amount), inline = false },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:AddBank")
AddEventHandler("ari_admin:AddBank", function (playerID, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    local playerGroup = xPlayer.getGroup()
    if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanAddBank then
        AddBank(playerID, amount)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Transferencia bancaria: $'..amount, type = 'success'})
        
        sendToDiscord("Transferencia Bancaria", 65280, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = GetPlayerName(playerID), inline = true },
            { name = 'Cantidad', value = ('$%d (Banco)'):format(amount), inline = false },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent('ari_admin:Kick')
AddEventHandler('ari_admin:Kick', function(playerId, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanKick then
        Kick(playerId, reason, xPlayer.getName())
        AdminAudit(source, 'KICK', GetPlayerName(playerId), reason)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Jugador expulsado', type = 'success'})
    else Error(source, "noPerms") end
end)

RegisterNetEvent('ari_admin:Ban')
AddEventHandler('ari_admin:Ban', function(playerId, time, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end
    local group = xPlayer.getGroup()
    time = tonumber(time) or 0
    if Config.Perms[group] and ((Config.Perms[group].CanBanTemp and time ~= 0) or (Config.Perms[group].CanBanPerm and time == 0)) then
        Ban(playerId, time, reason, xPlayer.getName())
        AdminAudit(source, time == 0 and 'BAN_PERM' or 'BAN_TEMP', GetPlayerName(playerId), reason)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Jugador baneado', type = 'success'})
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:Promote")
AddEventHandler("ari_admin:Promote", function (playerID, group)
    local xPlayer = ESX.GetPlayerFromId(source)
    local targetPlayer = ESX.GetPlayerFromId(playerID)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanPromote then
        if group ~= "superadmin" or xPlayer.getGroup() == "superadmin" then
            targetPlayer.setGroup(group)
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Promovido a '..group, type = 'success'})
            
            sendToDiscord("Rango Modificado", 3447003, {
                { name = 'Administrador', value = xPlayer.getName(), inline = true },
                { name = 'Usuario', value = targetPlayer.getName(), inline = true },
                { name = 'Nuevo Rango', value = group, inline = false },
            })
        end
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:Announcement")
AddEventHandler("ari_admin:Announcement", function(message)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanAnnounce then
        if AriAdmin.Announce and AriAdmin.Announce.Global then
            AriAdmin.Announce.Global(source, message)
        end
    else
        Error(source, "noPerms")
    end
end)

RegisterNetEvent("ari_admin:Teleport")
AddEventHandler("ari_admin:Teleport", function (targetId, action)
    local xPlayer = ESX.GetPlayerFromId(source)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanTeleport then
        Teleport(targetId, action)
        AdminAudit(source, action == 'bring' and 'BRING' or 'GOTO', GetPlayerName(targetId), nil)
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:Unban")
AddEventHandler("ari_admin:Unban", function(license)
    local xPlayer = ESX.GetPlayerFromId(source)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanUnban then
        Unban(license, xPlayer.getName())
        AdminAudit(source, 'UNBAN', license, nil)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Desbaneado: '..license, type = 'success'})
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:setJob")
AddEventHandler("ari_admin:setJob", function(target, job, rank)
    local xPlayer = ESX.GetPlayerFromId(source)
    local targetPlayer = ESX.GetPlayerFromId(target)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanSetJob then
        targetPlayer.setJob(job, rank)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Trabajo cambiado para '..targetPlayer.getName(), type = 'success'})
        AdminAudit(source, 'SET_JOB', targetPlayer.getName(), job .. ' grado ' .. tostring(rank))

        sendToDiscord("Trabajo Asignado", 3447003, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Usuario', value = targetPlayer.getName(), inline = true },
            { name = 'Trabajo', value = job, inline = true },
            { name = 'Grado', value = tostring(rank), inline = true },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:revive")
AddEventHandler("ari_admin:revive", function(target)
    local xPlayer = ESX.GetPlayerFromId(source)
    local targetPlayer = ESX.GetPlayerFromId(target)
    if Config.Perms[xPlayer.getGroup()] and Config.Perms[xPlayer.getGroup()].CanRevive then
        targetPlayer.triggerEvent('esx_ambulancejob:revive')
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Has revivido a '..targetPlayer.getName(), type = 'success'})
        AdminAudit(source, 'REVIVE', targetPlayer.getName(), nil)

        sendToDiscord("Jugador Revivido", 65280, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Usuario', value = targetPlayer.getName(), inline = true },
        })
    else Error(source, "noPerms") end
end)

RegisterNetEvent("ari_admin:CK")
AddEventHandler("ari_admin:CK", function(targetId)
    local xPlayer = ESX.GetPlayerFromId(source)
    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanCK then
        return Error(source, "noPerms")
    end
    if not tPlayer then
        return TriggerClientEvent('ox_lib:notify', source, {title = 'Error', description = 'Jugador no encontrado', type = 'error'})
    end

    local identifier = tPlayer.identifier
    local playerName = tPlayer.getName()
    local adminName = xPlayer.getName()

    -- Delete owned vehicles
    MySQL.query('DELETE FROM owned_vehicles WHERE owner = ?', {identifier})

    -- Reset money (cash and bank)
    tPlayer.setMoney(0)
    tPlayer.setAccountMoney('bank', 0)

    -- Clear inventory & weapons
    for i = #tPlayer.loadout, 1, -1 do tPlayer.removeWeapon(tPlayer.loadout[i].name) end
    for i = #tPlayer.inventory, 1, -1 do
        if tPlayer.inventory[i].count > 0 then
            tPlayer.removeInventoryItem(tPlayer.inventory[i].name, tPlayer.inventory[i].count)
        end
    end

    -- Reset job to unemployed
    tPlayer.setJob('unemployed', 0)

    -- Reset group to user
    tPlayer.setGroup('user')

    -- Update accounts in database directly to ensure persistence
    MySQL.update('UPDATE users SET job = ?, job_grade = ?, `group` = ?, accounts = ? WHERE identifier = ?',
        { 'unemployed', 0, 'user', '{"bank": 0, "money": 0}', identifier })

    TriggerClientEvent('ox_lib:notify', source, {title = 'CK', description = 'CK aplicado a ' .. playerName, type = 'warning'})
    DropPlayer(targetId, 'Has recibido un CK (Character Kill) por administración.')
    AdminAudit(source, 'CK', playerName, identifier)

    sendToDiscord("Character Kill (CK)", 16711680, {
        { name = 'Administrador', value = adminName, inline = true },
        { name = 'Usuario', value = playerName, inline = true },
        { name = 'Acción', value = 'Vehículos · Dinero · Inventario · Trabajo reseteados', inline = false },
    })
end)

RegisterNetEvent("ari_admin:GiveVehicle")
AddEventHandler("ari_admin:GiveVehicle", function(targetId, model)
    local xPlayer = ESX.GetPlayerFromId(source)
    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanSpawnVehicle then
        return Error(source, "noPerms")
    end
    if not tPlayer then
        return TriggerClientEvent('ox_lib:notify', source, {title = 'Error', description = 'Jugador no encontrado', type = 'error'})
    end

    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local plate = ""
    for i = 1, 8 do plate = plate .. string.sub(chars, math.random(1, #chars), math.random(1, #chars)) end

    local vehicleProps = { model = GetHashKey(model), plate = plate }

    MySQL.insert('INSERT INTO owned_vehicles (owner, plate, vehicle, stored, parking) VALUES (?, ?, ?, ?, ?)', {
        tPlayer.identifier, plate, json.encode(vehicleProps), 1, 'VespucciBoulevard'
    }, function(id)
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Vehículo '..model..' ('..plate..') entregado a '..tPlayer.getName(), type = 'success'})
        AdminAudit(source, 'GIVE_VEHICLE', tPlayer.getName(), model .. ' (' .. plate .. ')')

        sendToDiscord("Vehículo Entregado", 3447003, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = tPlayer.getName(), inline = true },
            { name = 'Modelo', value = model, inline = true },
            { name = 'Matrícula', value = plate, inline = true },
        })
    end)
end)

-- ==========================================
-- COMANDOS DE VEHÍCULOS
-- ==========================================
ESX.RegisterCommand('givecar', {'admin', 'superadmin'}, function(xPlayer, args, showError)
    local targetId = tonumber(args.id)
    local model = args.model
    local plate = args.plate

    if not targetId or not model then return showError("Sintaxis: /givecar [id] [modelo] [matricula (Opcional)]") end
    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not tPlayer then return showError("Jugador no encontrado.") end

    if not plate then
        local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        plate = ""
        for i = 1, 8 do plate = plate .. string.sub(chars, math.random(1, #chars), math.random(1, #chars)) end
    else plate = string.upper(plate) end

    local vehicleProps = { model = GetHashKey(model), plate = plate }

    MySQL.insert('INSERT INTO owned_vehicles (owner, plate, vehicle, stored, parking) VALUES (?, ?, ?, ?, ?)', {
        tPlayer.identifier, plate, json.encode(vehicleProps), 1, 'VespucciBoulevard'
    }, function(id)
        TriggerClientEvent('ox_lib:notify', xPlayer.source, {title = 'Admin', description = 'Vehículo '..model..' ('..plate..') entregado a '..tPlayer.getName(), type = 'success'})
        
        sendToDiscord("Vehículo Entregado", 3447003, {
            { name = 'Administrador', value = xPlayer.getName(), inline = true },
            { name = 'Receptor', value = tPlayer.getName(), inline = true },
            { name = 'Modelo', value = model, inline = true },
            { name = 'Matrícula', value = plate, inline = true },
        })
    end)
end, true, {help = "Dar un coche a un jugador", validate = false, arguments = {
    {name = 'id', help = 'ID del jugador', type = 'any'}, {name = 'model', help = 'Modelo', type = 'any'}, {name = 'plate', help = 'Matrícula (Opcional)', type = 'any'}
}})

ESX.RegisterCommand('delcar', {'admin', 'superadmin'}, function(xPlayer, args, showError)
    local target = args.target
    local plate = args.plate

    if not target or not plate then return showError("Sintaxis: /delcar [id/license] [matricula]") end
    plate = string.upper(plate)
    local identifier = target

    if tonumber(target) then
        local tPlayer = ESX.GetPlayerFromId(tonumber(target))
        if tPlayer then identifier = tPlayer.identifier else return showError("Jugador ID no conectado. Usa su license.") end
    end

    MySQL.query('DELETE FROM owned_vehicles WHERE owner = ? AND plate = ?', {identifier, plate}, function(result)
        if result.affectedRows > 0 then
            xPlayer.showNotification("Vehículo eliminado correctamente.")
            sendToDiscord("Vehículo Eliminado", 16711680, {
                { name = 'Administrador', value = xPlayer.getName(), inline = true },
                { name = 'Propietario', value = identifier, inline = true },
                { name = 'Matrícula', value = plate, inline = false },
            })
        else xPlayer.showNotification("No se encontró ningún vehículo.") end
    end)
end, true, {help = "Eliminar un coche", validate = false, arguments = {
    {name = 'target', help = 'ID o License', type = 'any'}, {name = 'plate', help = 'Matrícula', type = 'string'}
}})

ESX.RegisterCommand('carlist', {'admin', 'superadmin'}, function(xPlayer, args, showError)
    local target = args.target
    if not target then return showError("Sintaxis: /carlist [id/license]") end

    local identifier, targetName = target, target
    if tonumber(target) then
        local tPlayer = ESX.GetPlayerFromId(tonumber(target))
        if tPlayer then identifier = tPlayer.identifier targetName = tPlayer.getName()
        else return showError("Jugador ID no conectado. Usa su license.") end
    end

    MySQL.query('SELECT * FROM owned_vehicles WHERE owner = ?', {identifier}, function(result)
        TriggerClientEvent('ari_admin:showCarList', xPlayer.source, result, targetName)
    end)
end, true, {help = "Lista de coches", validate = false, arguments = {{name = 'target', help = 'ID o License', type = 'any'}}})

-- ==========================================
-- COMANDOS DE CONSOLA (BAN, UNBAN, BANLIST OFFLINE)
-- ==========================================

RegisterCommand('banlist', function(source, args, rawCommand)
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        if not Config.Perms[xPlayer.getGroup()] or (not Config.Perms[xPlayer.getGroup()].CanBanPerm) then return end
    end

    MySQL.query('SELECT * FROM bans', {}, function(result)
        if #result == 0 then print("^3[AriAdmin] No hay baneos.^0") return end

        if source == 0 then
            print("^4================ LISTA DE BANEADOS ================^0")
            for i=1, #result do
                local b = result[i]
                local timeText = "Permanente"
                if b.time ~= 0 then
                    local timeLeft = math.floor((b.time - os.time()) / 60)
                    timeText = (timeLeft <= 0) and "Expirado" or timeLeft .. " mins"
                end
                print(("^3Nombre: ^0%s | ^3Lic: ^0%s | ^3Disc: ^0%s | ^3IP: ^0%s | ^3HWID: ^0%s | ^3Razón: ^0%s | ^3T: ^0%s"):format(
                    b.name or "N/A", b.license or "N/A", b.discord or "N/A", b.ip or "N/A", b.hwid or "N/A", b.reason, timeText
                ))
            end
            print("^4===================================================^0")
        end
    end)
end, false)

RegisterCommand('ban', function(source, args, rawCommand)
    local adminName = "Consola"
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanBanTemp then return end
        adminName = xPlayer.getName()
    end

    local targetId, time = tonumber(args[1]), tonumber(args[2])
    local reason = table.concat(args, " ", 3)

    if not targetId or not time then return print("^1Sintaxis: ban [id] [tiempo (0=Perm)] [razon]^0") end
    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not tPlayer then return print("^1Error: Jugador no encontrado.^0") end
    
    if reason == "" then reason = "Baneado por Administrador." end
    Ban(targetId, time, reason, adminName)

    if source == 0 then print("^2[AriAdmin] Has baneado a " .. tPlayer.getName() .. "^0")
    else TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Jugador baneado', type = 'success'}) end
end, false)

RegisterCommand('unban', function(source, args, rawCommand)
    local adminName = "Consola"
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanUnban then return end
        adminName = xPlayer.getName()
    end

    local input = args[1]
    if not input then return print("^1Sintaxis: unban [license: / discord: / ip: / hwid:]^0") end

    if string.match(input, 'char1:') then input = "license:" .. string.gsub(input, "char1:", "") end
    Unban(input, adminName)

    if source == 0 then print("^2[AriAdmin] Has desbaneado: " .. input .. "^0")
    else TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Desbaneado: '..input, type = 'success'}) end
end, false)

RegisterCommand('banoffline', function(source, args, rawCommand)
    local adminName = "Consola"
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanBanTemp then return end
        adminName = xPlayer.getName()
    end

    local input, time = args[1], tonumber(args[2])
    local reason = table.concat(args, " ", 3)

    if not input or not time then return print("^1Sintaxis: banoffline [license/discord/ip/hwid] [tiempo] [razon]^0") end
    if string.match(input, 'char1:') then input = "license:" .. string.gsub(input, "char1:", "") end
    if reason == "" then reason = "Baneado offline por Administrador." end

    local ip, discord, hwid = nil, nil, nil
    if string.match(input, 'discord:') then discord = input
    elseif string.match(input, 'ip:') then ip = string.gsub(input, "ip:", "")
    elseif string.match(input, 'hwid:') then hwid = string.gsub(input, "hwid:", "") end

    local timeToDb = time
    if time ~= 0 then timeToDb = (os.time() + (time * 60)) end

    MySQL.insert('INSERT INTO bans (license, ip, discord, hwid, name, time, reason) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { input, ip, discord, hwid, "Desconocido (Offline)", timeToDb, reason },
        function(id)
            if source == 0 then print("^2[AriAdmin] Baneo offline insertado: " .. input .. "^0") end
            
            sendToDiscord("Baneo Offline", 16711680, {
                { name = 'Administrador', value = adminName, inline = true },
                { name = 'Identificador', value = input, inline = true },
                { name = 'Duración', value = ('%d minutos'):format(time), inline = true },
                { name = 'Motivo', value = reason, inline = false },
            })
    end)
end, false)

-- ==========================================
-- SISTEMA DE WARNS Y WIPE DE INVENTARIO
-- ==========================================
local playerWarns = {}

RegisterNetEvent('ari_admin:Warn')
AddEventHandler('ari_admin:Warn', function(targetId, reason)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanKick then return end

    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not tPlayer then return end

    local identifier = tPlayer.identifier

    MySQL.query('SELECT COUNT(*) as count FROM admin_warns WHERE license = ?', {identifier}, function(result)
        local warns = (result[1] and result[1].count or 0) + 1

        MySQL.insert('INSERT INTO admin_warns (license, player_name, admin_name, reason, warn_count) VALUES (?, ?, ?, ?, ?)',
            {identifier, tPlayer.getName(), xPlayer.getName(), reason, warns},
            function()
                if warns >= 3 then
                    MySQL.query('DELETE FROM admin_warns WHERE license = ?', {identifier})
                    local kickReason = "Has sido expulsado (3/3 Warns). Última razón: " .. reason
                    Kick(targetId, kickReason, xPlayer.getName())
                else
                    TriggerClientEvent('ari_admin:ShowWarnAlert', targetId, reason, warns)
                    TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Advertencia a '..tPlayer.getName()..' ('..warns..'/3)', type = 'warning'})
                    AdminAudit(source, 'WARN', tPlayer.getName(), reason)

                    sendToDiscord("Nueva Advertencia", 16753920, {
                        { name = 'Administrador', value = xPlayer.getName(), inline = true },
                        { name = 'Usuario', value = tPlayer.getName(), inline = true },
                        { name = 'Advertencia', value = ('%d/3'):format(warns), inline = true },
                        { name = 'Razón', value = reason, inline = false },
                    })
                end
            end
        )
    end)
end)

RegisterNetEvent('ari_admin:RemoveWarn')
AddEventHandler('ari_admin:RemoveWarn', function(warnId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanUnban then return end

    MySQL.query('DELETE FROM admin_warns WHERE id = ?', {warnId}, function()
        TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Advertencia eliminada', type = 'success'})
    end)
end)

RegisterNetEvent('ari_admin:WipeInventory')
AddEventHandler('ari_admin:WipeInventory', function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not Config.Perms[xPlayer.getGroup()] or not Config.Perms[xPlayer.getGroup()].CanOpenPlayerInventory then return end

    local tPlayer = ESX.GetPlayerFromId(targetId)
    if not tPlayer then return end

    for i=#tPlayer.loadout, 1, -1 do tPlayer.removeWeapon(tPlayer.loadout[i].name) end
    for i=#tPlayer.inventory, 1, -1 do
        if tPlayer.inventory[i].count > 0 then tPlayer.removeInventoryItem(tPlayer.inventory[i].name, tPlayer.inventory[i].count) end
    end

    TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Inventario de '..tPlayer.getName()..' vaciado', type = 'success'})
    TriggerClientEvent('ox_lib:notify', targetId, {title = 'Admin', description = 'Un administrador ha vaciado tu inventario', type = 'error'})
    AdminAudit(source, 'WIPE_INVENTORY', tPlayer.getName(), nil)

    sendToDiscord("Wipe de Inventario", 16711680, {
        { name = 'Administrador', value = xPlayer.getName(), inline = true },
        { name = 'Usuario', value = tPlayer.getName(), inline = true },
        { name = 'Acción', value = 'Inventario y armas eliminados', inline = false },
    })
end)

-- ==========================================
-- PRINTS DE INICIO (ARI ADMIN SYSTEM)
-- ==========================================
CreateThread(function()
    local resourceName = GetCurrentResourceName()
    local version = GetResourceMetadata(resourceName, 'version', 0) or "3.0.0"
    local author = GetResourceMetadata(resourceName, 'author', 0) or "Ari"

    Wait(500)
    print("^5╔══════════════════════════════════════════════════╗^0")
    print("^5║             ^4🛡️  ARI ADMIN SYSTEM  🛡️             ^5║^0")
    print("^5╠══════════════════════════════════════════════════╣^0")
    print("^5║  ^2> Recurso: ^0" .. string.format("%-33s", resourceName) .. "^5║^0")
    print("^5║  ^2> Versión: ^0" .. string.format("%-33s", version) .. "^5║^0")
    print("^5║  ^2> Autora:  ^0" .. string.format("%-33s", author) .. "^5║^0")
    print("^5║  ^2> Licencias: ^5HWID, IP Y DISCORD ACTIVOS       ^5║^0")
    print("^5╠══════════════════════════════════════════════════╣^0")
    print("^5║        ^3¡Sistema operativo y listo, Ari!         ^5║^0")
    print("^5╚══════════════════════════════════════════════════╝^0")
end)