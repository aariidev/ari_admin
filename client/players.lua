local function showPlayerProfileMenu(player)
    CreateThread(function()
        Wait(50)
        OpenPlayerProfileMenu(player)
    end)
end

function OpenPlayerListMenu()
    if not AriAdminClient.HasPerm('CanTeleport') and not AriAdminClient.HasPerm('CanKick') then
        return lib.notify({ title = 'Admin', description = AriAdmin.L('access_denied'), type = 'error' })
    end

    ESX.TriggerServerCallback('ari_admin:getPlayers', function(players)
        if not players then
            return lib.notify({ title = 'Admin', description = AriAdmin.L('no_players'), type = 'inform' })
        end

        local playerCount = 0
        for _ in pairs(players) do playerCount = playerCount + 1 end
        if playerCount == 0 then
            return lib.notify({ title = 'Admin', description = AriAdmin.L('no_players'), type = 'inform' })
        end

        local function buildAndShowList(search)
            local options = {}
            search = search and search ~= '' and string.lower(search) or nil

            for _, p in pairs(players) do
                local idStr = tostring(p.playerid)
                local nameLower = string.lower(p.name or '')
                if not search
                    or string.find(nameLower, search, 1, true)
                    or string.find(idStr, search, 1, true)
                then
                    options[#options + 1] = {
                        title = ('[%s] %s'):format(p.playerid, p.name),
                        description = ('%s | %dms'):format(p.job or '?', p.ping or 0),
                        icon = 'user',
                        onSelect = function()
                            showPlayerProfileMenu(p)
                        end,
                    }
                end
            end

            if #options == 0 then
                options[1] = {
                    title = AriAdmin.L('no_results'),
                    icon = 'user-slash',
                    disabled = true,
                }
            end

            table.insert(options, 1, {
                title = AriAdmin.L('search_player'),
                description = 'Filtrar por nombre o ID',
                icon = 'magnifying-glass',
                onSelect = function()
                    local input = lib.inputDialog(AriAdmin.L('search_player'), {
                        { type = 'input', label = 'Nombre o ID', required = false },
                    })
                    if not input then
                        return buildAndShowList(nil)
                    end
                    buildAndShowList(input[1])
                end,
            })

            lib.registerContext({
                id = 'ari_admin_playerlist',
                title = AriAdmin.L('menu_players'),
                menu = 'ari_admin_main',
                options = options,
            })
            lib.showContext('ari_admin_playerlist')
        end

        buildAndShowList(nil)
    end)
end

function OpenPlayerProfileMenu(player)
    if not player or not player.playerid then
        return lib.notify({ title = 'Admin', description = 'Jugador no válido', type = 'error' })
    end

    local targetId = tonumber(player.playerid)
    local targetName = player.name or 'Desconocido'
    local targetIdentifier = player.identifier
    local profileMenuId = 'ari_admin_player_profile_' .. targetId

    local function renderProfile(warns)
        local warnCount = warns and #warns or 0
        local options = {
            {
                title = AriAdmin.L('player_profile') .. ': ' .. targetName,
                description = AriAdmin.L('warns_count', warnCount) .. '\n' .. AriAdmin.L('cash_bank', tostring(player.cash or 0), tostring(player.bank or 0)),
                icon = 'id-card',
                iconColor = '#4fc3f7',
                disabled = true,
            },
            {
                title = AriAdmin.L('identifiers'),
                description = targetIdentifier or 'N/A',
                icon = 'fingerprint',
                onSelect = function()
                    if targetIdentifier then
                        lib.setClipboard(targetIdentifier)
                        lib.notify({ title = 'Admin', description = 'Copiado', type = 'success' })
                    end
                end,
            },
            {
                title = AriAdmin.L('note_view'),
                icon = 'note-sticky',
                onSelect = function() OpenNotesMenu(targetIdentifier, targetName) end,
            },
        }

        if AriAdminClient.HasPerm('CanTeleport') then
            options[#options + 1] = { title = 'Ir a él (Goto)', icon = 'arrow-right', onSelect = function() TriggerServerEvent('ari_admin:Teleport', targetId, 'goto') end }
            options[#options + 1] = { title = 'Traer (Bring)', icon = 'arrow-left', onSelect = function() TriggerServerEvent('ari_admin:Teleport', targetId, 'bring') end }
        end
        if AriAdminClient.HasPerm('CanSpectate') then
            options[#options + 1] = { title = 'Espectear', icon = 'eye', onSelect = function() ToggleSpectate(targetId) end }
        end
        if AriAdminClient.HasPerm('CanRevive') then
            options[#options + 1] = { title = 'Curar / Revivir', icon = 'medkit', onSelect = function() TriggerServerEvent('ari_admin:revive', targetId) end }
        end
        if AriAdminClient.HasPerm('CanFreeze') then
            options[#options + 1] = { title = 'Congelar', icon = 'snowflake', onSelect = function() TriggerServerEvent('ari_admin:FreezePlayer', targetId, true) end }
            options[#options + 1] = { title = 'Descongelar', icon = 'fire', onSelect = function() TriggerServerEvent('ari_admin:FreezePlayer', targetId, false) end }
        end
        if AriAdminClient.HasPerm('CanGiveItem') then
            options[#options + 1] = {
                title = 'Dar Item',
                icon = 'box',
                onSelect = function()
                    local input = lib.inputDialog('Dar Item', { 'Spawncode', 'Cantidad' })
                    if input and input[1] and input[2] then TriggerServerEvent('ari_admin:AddItem', targetId, input[1], tonumber(input[2])) end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanAddCash') or AriAdminClient.HasPerm('CanAddBank') then
            options[#options + 1] = {
                title = 'Dar Dinero',
                icon = 'money-bill',
                onSelect = function()
                    local input = lib.inputDialog('Dar Dinero', {
                        { type = 'number', label = 'Cantidad' },
                        { type = 'select', label = 'Tipo', options = { { value = 'cash', label = 'Efectivo' }, { value = 'bank', label = 'Banco' } } },
                    })
                    if input and input[1] and input[2] then
                        if input[2] == 'cash' and AriAdminClient.HasPerm('CanAddCash') then
                            TriggerServerEvent('ari_admin:AddCash', targetId, input[1])
                        elseif input[2] == 'bank' and AriAdminClient.HasPerm('CanAddBank') then
                            TriggerServerEvent('ari_admin:AddBank', targetId, input[1])
                        end
                    end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanSetJob') then
            options[#options + 1] = {
                title = 'Dar Trabajo',
                icon = 'briefcase',
                onSelect = function()
                    local input = lib.inputDialog('Set Job', { 'Nombre del Job', 'Grado' })
                    if input and input[1] and input[2] then TriggerServerEvent('ari_admin:setJob', targetId, input[1], tonumber(input[2])) end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanSpawnVehicle') then
            options[#options + 1] = {
                title = 'Dar Vehículo',
                icon = 'car',
                onSelect = function()
                    local input = lib.inputDialog('Dar Vehículo', { { type = 'select', label = 'Vehículo', options = vehicleModelList, searchable = true } })
                    if input and input[1] then TriggerServerEvent('ari_admin:GiveVehicle', targetId, input[1]) end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanOpenPlayerInventory') then
            options[#options + 1] = {
                title = 'Ver Inventario',
                icon = 'box',
                onSelect = function()
                    ESX.TriggerServerCallback('ari_admin:getPlayerInventory', function(data)
                        OpenPlayerInventoryMenu({ name = targetName, playerid = targetId, identifier = targetIdentifier, profileMenuId = profileMenuId }, data)
                    end, targetId)
                end,
            }
            options[#options + 1] = {
                title = 'Ver Vehículos',
                icon = 'car',
                onSelect = function()
                    ESX.TriggerServerCallback('ari_admin:getPlayerVehicles', function(vehicles)
                        OpenPlayerVehiclesMenu({ name = targetName, playerid = targetId, identifier = targetIdentifier, profileMenuId = profileMenuId }, vehicles)
                    end, targetIdentifier)
                end,
            }
        end
        if AriAdminClient.HasPerm('CanKick') then
            options[#options + 1] = {
                title = 'Advertir (Warn)',
                icon = 'triangle-exclamation',
                onSelect = function()
                    local reason = AriAdminClient.RequireReason('Advertir a ' .. targetName)
                    if reason then TriggerServerEvent('ari_admin:Warn', targetId, reason) end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanOpenPlayerInventory') then
            options[#options + 1] = {
                title = 'Limpiar Inventario (Wipe)',
                icon = 'trash',
                iconColor = '#ef5350',
                onSelect = function()
                    if not AriAdminClient.ConfirmDestructive('Wipe', 'Vaciar inventario de ' .. targetName) then return end
                    TriggerServerEvent('ari_admin:WipeInventory', targetId)
                end,
            }
        end
        if AriAdminClient.HasPerm('CanKick') then
            options[#options + 1] = {
                title = 'Expulsar (Kick)',
                icon = 'gavel',
                onSelect = function()
                    local reason = AriAdminClient.RequireReason('Kick')
                    if reason then TriggerServerEvent('ari_admin:Kick', targetId, reason) end
                end,
            }
        end
        if AriAdminClient.HasPerm('CanBanTemp') or AriAdminClient.HasPerm('CanBanPerm') then
            options[#options + 1] = {
                title = 'Banear',
                icon = 'ban',
                iconColor = '#d32f2f',
                onSelect = function()
                    local input = lib.inputDialog('Banear', {
                        { type = 'number', label = 'Tiempo (0 = Perm)' },
                        { type = 'input', label = AriAdmin.L('reason_required'), required = true },
                    })
                    if not input or not input[2] then return end
                    local mins = tonumber(input[1]) or 0
                    if mins == 0 and Config.DoubleConfirm and Config.DoubleConfirm.BanPerm then
                        if not AriAdminClient.ConfirmDestructive('Ban permanente', targetName) then return end
                    end
                    TriggerServerEvent('ari_admin:Ban', targetId, mins, input[2])
                end,
            }
        end
        if AriAdminClient.HasPerm('CanCK') then
            options[#options + 1] = {
                title = 'CK (Character Kill)',
                icon = 'skull',
                iconColor = '#b71c1c',
                onSelect = function()
                    if not AriAdminClient.ConfirmDestructive('CK', 'Aplicar CK a ' .. targetName) then return end
                    TriggerServerEvent('ari_admin:CK', targetId)
                end,
            }
        end

        lib.registerContext({
            id = profileMenuId,
            title = targetName,
            menu = 'ari_admin_playerlist',
            options = options,
        })
        lib.showContext(profileMenuId)
    end

    if targetIdentifier and targetIdentifier ~= '' then
        ESX.TriggerServerCallback('ari_admin:getPlayerWarns', renderProfile, targetIdentifier)
    else
        renderProfile({})
    end
end

OpenTargetPlayerMenu = OpenPlayerProfileMenu