ESX = exports.es_extended:getSharedObject()
local isSpectating, noclipActive, frozen, showNames, isVanished = false, false, false, false, false
local playerID = nil
local noclipSpeed = 1.0
local noclipEntity = nil
local showCoordsHUD = false
local serverInfo = nil
local freezeEffect = nil

-- vehicleModelList se carga en client/bootstrap.lua desde data/vehicles.json

pcall(function() lib.versionCheck('aariidev/ari_admin') end)

function OpenAdminMainMenu()
    local options = {
        {
            title = AriAdmin.L('menu_self'),
            description = 'Noclip · Vanish · Godmode · TPs · HUD',
            icon = 'user-shield',
            iconColor = '#4fc3f7',
            menu = 'ari_admin_self'
        },
    }

    if AriAdminClient.HasPerm('CanTeleport') or AriAdminClient.HasPerm('CanKick') or AriAdminClient.HasPerm('CanBanTemp') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_players'),
            description = 'TP · Freeze · Revive · Items · Warn · Ban',
            icon = 'users',
            iconColor = '#81c784',
            onSelect = function() OpenPlayerListMenu() end
        }
    end

    if AriAdminClient.HasPerm('CanSpawnVehicle') or AriAdminClient.HasPerm('CanNoClip') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_vehicles'),
            description = 'Spawn · Repair · Max Tune · Delete',
            icon = 'car',
            iconColor = '#ffb74d',
            menu = 'ari_admin_vehicles'
        }
    end

    if AriAdminClient.HasPerm('CanTeleport') or AriAdminClient.HasPerm('CanTpWp') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_tps'),
            description = 'Zonas clave del mapa al instante',
            icon = 'location-dot',
            iconColor = '#ce93d8',
            onSelect = function() OpenQuickTeleportsMenu() end
        }
    end

    if AriAdmin.CanOpenPanel() then
        options[#options + 1] = {
            title = AriAdmin.L('menu_server'),
            description = 'Dashboard · Bans · Clima · Hora · Anuncios',
            icon = 'server',
            iconColor = '#90caf9',
            onSelect = function() OpenServerMenu() end
        }
    end

    options[#options + 1] = {
        title = AriAdmin.L('menu_reports'),
        description = 'Ver y gestionar reportes de jugadores',
        icon = 'ticket',
        iconColor = '#fff176',
        onSelect = function()
            if openReportsList then openReportsList() end
        end
    }

    if AriAdminClient.HasPerm('CanKick') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_audit'),
            description = 'Últimas acciones del staff',
            icon = 'clock-rotate-left',
            iconColor = '#90caf9',
            onSelect = function() OpenAuditMenu() end
        }
    end

    if AriAdminClient.HasPerm('CanBanTemp') or AriAdminClient.HasPerm('CanBanPerm') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_offline'),
            description = 'Buscar y banear jugadores offline',
            icon = 'user-slash',
            iconColor = '#ef5350',
            onSelect = function() OpenOfflineMenu() end
        }
    end

    if AriAdmin.CanOpenPanel() then
        options[#options + 1] = {
            title = AriAdmin.L('menu_duty'),
            description = AriAdminClient.onDuty and AriAdmin.L('duty_on') or AriAdmin.L('duty_off'),
            icon = AriAdminClient.onDuty and 'toggle-on' or 'toggle-off',
            iconColor = AriAdminClient.onDuty and '#66bb6a' or '#90caf9',
            onSelect = function() OpenDutyToggle() end
        }
    end

    if isAriDev and openDevPanel then
        options[#options + 1] = {
            title = 'Panel Desarrollador',
            description = 'IP Ban · Expulsión global',
            icon = 'code',
            iconColor = '#ce93d8',
            onSelect = function() openDevPanel() end
        }
    end

    lib.registerContext({ id = 'ari_admin_main', title = AriAdmin.L('panel_title'), options = options })
    lib.showContext('ari_admin_main')
end

-- ==========================================
-- MENÚ: MI PERSONAJE
-- ==========================================
lib.registerContext({
    id = 'ari_admin_self',
    title = 'Opciones de Personaje',
    menu = 'ari_admin_main',
    options = {
        {
            title = 'Herramientas',
            description = 'Noclip · Vanish · ESP · Godmode',
            icon = 'screwdriver-wrench',
            iconColor = '#ce93d8',
            disabled = true
        },
        {
            title = 'Noclip (Cámara Libre)',
            description = 'Vuela invisible. WASD + ratón. [Scroll] velocidad',
            icon = 'ghost',
            iconColor = '#b39ddb',
            onSelect = function() ToggleNoclip() end
        },
        {
            title = 'Invisibilidad (Vanish)',
            description = 'Vuélvete invisible para todos',
            icon = 'mask',
            iconColor = '#b39ddb',
            onSelect = function() ToggleVanish() end
        },
        {
            title = 'ESP (Ver Nombres)',
            description = 'Muestra nombres, ID, vida y distancia sobre jugadores',
            icon = 'eye',
            iconColor = '#b39ddb',
            onSelect = function() ToggleNames() end
        },
        {
            title = 'Godmode',
            description = 'Toggle: inmunidad total a daño',
            icon = 'heart',
            iconColor = '#ef5350',
            onSelect = function() TriggerServerEvent("ari_admin:God", GetPlayerServerId(PlayerId())) end
        },
        {
            title = 'Salud y Armadura',
            description = 'Curar · Chaleco · HUD',
            icon = 'heart-pulse',
            iconColor = '#81c784',
            disabled = true
        },
        {
            title = 'Curar Personaje',
            description = 'Restaura la vida al 100%',
            icon = 'medkit',
            iconColor = '#66bb6a',
            onSelect = function()
                SetEntityHealth(PlayerPedId(), 200)
                lib.notify({title = 'Admin', description = 'Te has curado', type = 'success'})
            end
        },
        {
            title = 'Poner Chaleco',
            description = '100% de armadura al instante',
            icon = 'shield-alt',
            iconColor = '#42a5f5',
            onSelect = function()
                AddArmourToPed(PlayerPedId(), 100)
                lib.notify({title = 'Admin', description = 'Chaleco equipado', type = 'success'})
            end
        },
        {
            title = 'Mostrar Coordenadas (HUD)',
            description = 'Toggle: coordenadas + FPS en pantalla',
            icon = 'crosshairs',
            iconColor = '#ffa726',
            onSelect = function()
                showCoordsHUD = not showCoordsHUD
                local msg = showCoordsHUD and 'HUD activado' or 'HUD desactivado'
                lib.notify({title = 'Admin', description = msg, type = showCoordsHUD and 'success' or 'error'})
            end
        },
        {
            title = 'Teletransportes',
            description = 'Waypoint · Coordenadas · Copiar posición',
            icon = 'map-location-dot',
            iconColor = '#4fc3f7',
            disabled = true
        },
        {
            title = 'TP al Marcador',
            description = 'Teletranspórtate a tu waypoint del mapa',
            icon = 'map-marker-alt',
            iconColor = '#4fc3f7',
            onSelect = function() TeleportToWaypoint() end
        },
        {
            title = 'TP a Coordenadas',
            description = 'Ej: 333.6, -135.4, 39.0 (heading opcional)',
            icon = 'location-arrow',
            iconColor = '#4fc3f7',
            onSelect = function()
                local input = lib.inputDialog('TP a Coordenadas Exactas', {
                    {type = 'input', label = 'X, Y, Z, [Heading]', required = true}
                })

                if input and input[1] then
                    local parsed = {}
                    for num in string.gmatch(input[1], "([^,]+)") do
                        table.insert(parsed, tonumber(num))
                    end

                    if #parsed >= 3 then
                        SetEntityCoords(PlayerPedId(), parsed[1] + 0.0, parsed[2] + 0.0, parsed[3] + 0.0, false, false, false, false)
                        if parsed[4] then SetEntityHeading(PlayerPedId(), parsed[4] + 0.0) end
                        lib.notify({title = 'Admin', description = 'Teletransportado con éxito', type = 'success'})
                    else
                        lib.notify({title = 'Error', description = 'Formato inválido. Usa: X, Y, Z', type = 'error'})
                    end
                end
            end
        },
        {
            title = 'Copiar Coordenadas',
            description = 'Copia vector4 al portapapeles',
            icon = 'clipboard',
            iconColor = '#4fc3f7',
            onSelect = function() CopyCoords() end
        }
    }
})

-- Teletransportes rápidos: client/menus_extra.lua (OpenQuickTeleportsMenu)

-- ==========================================
-- MENÚ: VEHÍCULOS
-- ==========================================
lib.registerContext({
    id = 'ari_admin_vehicles',
    title = 'Gestión de Vehículos',
    menu = 'ari_admin_main',
    options = {
        {
            title = 'Spawnear Vehículo',
            description = 'Crear vehículos',
            icon = 'car',
            iconColor = '#ffb74d',
            disabled = true
        },
        {
            title = 'Aparecer por Nombre',
            description = 'Escribe el modelo (ej: t20, adder)',
            icon = 'plus-circle',
            iconColor = '#ffb74d',
            onSelect = function()
                local input = lib.inputDialog('Spawnear Vehículo', {'Modelo (ej: t20)'})
                if input and input[1] then SpawnVehicle(input[1]) end
            end
        },
        {
            title = 'Buscar en Lista',
            description = 'Selecciona de la lista completa de vehículos',
            icon = 'search',
            iconColor = '#ffb74d',
            onSelect = function()
                local input = lib.inputDialog('Buscar Vehículo', {
                    { type = 'select', label = 'Vehículo', options = vehicleModelList, searchable = true }
                })
                if input and input[1] then SpawnVehicle(input[1]) end
            end
        },
        {
            title = 'Acciones',
            description = 'Reparar · Tune · Voltear · Borrar',
            icon = 'screwdriver-wrench',
            iconColor = '#90caf9',
            disabled = true
        },
        {
            title = 'Reparar Vehículo',
            description = 'Repara el vehículo actual al instante',
            icon = 'wrench',
            iconColor = '#66bb6a',
            onSelect = function() FixVehicle() end
        },
        {
            title = 'Maxear (Full Tune)',
            description = 'Motor · Frenos · Transmisión · Turbo al máximo',
            icon = 'gauge-high',
            iconColor = '#ffa726',
            onSelect = function() MaxVehicle() end
        },
        {
            title = 'Voltear Vehículo',
            description = 'Pon el coche sobre sus 4 ruedas',
            icon = 'undo',
            iconColor = '#90caf9',
            onSelect = function()
                local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                if veh ~= 0 then SetVehicleOnGroundProperly(veh) end
            end
        },
        {
            title = 'Borrar Vehículo Actual',
            description = 'Elimina el vehículo en el que estás o el más cercano',
            icon = 'trash',
            iconColor = '#ef5350',
            onSelect = function() DeleteVehicle() end
        },
        {
            title = 'Limpiar Zona',
            description = 'Borra vehículos vacíos en un radio de 50m',
            icon = 'broom',
            iconColor = '#ef5350',
            onSelect = function() ClearVehiclesInRadius() end
        }
    }
})

function OpenServerMenu()
    local options = {
        {
            title = 'Dashboard',
            description = 'Estado del servidor, jugadores, recursos',
            icon = 'server',
            iconColor = '#90caf9',
            onSelect = function() OpenDashboardMenu() end,
        },
    }

    if AriAdminClient.HasPerm('CanUnban') or AriAdminClient.HasPerm('CanBanTemp') then
        options[#options + 1] = {
            title = 'Lista de Baneados',
            description = 'Ver baneados y desbanear desde el menú',
            icon = 'ban',
            iconColor = '#ef5350',
            onSelect = function() OpenBanListMenu() end,
        }
    end

    if AriAdminClient.HasPerm('CanChangeWeather') then
        options[#options + 1] = {
            title = 'Cambiar Clima',
            description = 'EXTRA · SOL · LLUVIA · TORMENTA · NIEVE',
            icon = 'cloud-sun',
            iconColor = '#4fc3f7',
            onSelect = function()
                local input = lib.inputDialog('Cambiar Clima', {
                    { type = 'select', label = 'Clima', options = {
                        { value = 'EXTRASUNNY', label = 'Extra Soleado' },
                        { value = 'CLEAR', label = 'Despejado' },
                        { value = 'CLOUDS', label = 'Nublado' },
                        { value = 'SMOG', label = 'Niebla' },
                        { value = 'FOGGY', label = 'Niebla densa' },
                        { value = 'OVERCAST', label = 'Cubierto' },
                        { value = 'RAIN', label = 'Lluvia' },
                        { value = 'THUNDER', label = 'Tormenta' },
                        { value = 'CLEARING', label = 'Despejando' },
                        { value = 'SNOW', label = 'Nevada' },
                        { value = 'SNOWLIGHT', label = 'Nieve ligera' },
                        { value = 'BLIZZARD', label = 'Ventisca' },
                        { value = 'HALLOWEEN', label = 'Halloween' },
                    } },
                })
                if input and input[1] then TriggerServerEvent('ari_admin:Weather', input[1]) end
            end,
        }
    end

    if AriAdminClient.HasPerm('CanFreezeWeather') then
        options[#options + 1] = {
            title = 'Toggle Clima Dinámico',
            icon = 'snowflake',
            iconColor = '#4fc3f7',
            onSelect = function() TriggerServerEvent('ari_admin:freezeWeather') end,
        }
    end

    if AriAdminClient.HasPerm('CanChangeTime') then
        options[#options + 1] = {
            title = 'Cambiar Hora',
            icon = 'clock',
            iconColor = '#4fc3f7',
            onSelect = function()
                local input = lib.inputDialog('Cambiar Hora', { 'Hora (0-23)', 'Minuto (0-59)' })
                if input and input[1] and input[2] then
                    TriggerServerEvent('ari_admin:Time', input[1] .. ':' .. input[2])
                end
            end,
        }
    end

    if AriAdminClient.HasPerm('CanBlackout') then
        options[#options + 1] = {
            title = 'Apagón (Blackout)',
            icon = 'lightbulb',
            iconColor = '#ffa726',
            onSelect = function() TriggerServerEvent('ari_admin:Blackout') end,
        }
    end

    if AriAdminClient.HasPerm('CanAnnounce') then
        options[#options + 1] = {
            title = AriAdmin.L('menu_announce') or 'Enviar Anuncio',
            description = 'Mensaje global vía ari_okokChat + overlay cyberpunk',
            icon = 'bullhorn',
            iconColor = '#ff006e',
            onSelect = function()
                local input = lib.inputDialog('Anuncio Global', {
                    { type = 'textarea', label = 'Mensaje', required = true, min = 3, max = 300 },
                })
                if input and input[1] and input[1]:gsub('%s', '') ~= '' then
                    TriggerServerEvent('ari_admin:server:sendAnnounce', input[1])
                end
            end,
        }
    end

    if AriAdminClient.HasPerm('CanRevive') then
        options[#options + 1] = {
            title = 'Revivir a Todos',
            icon = 'hospital',
            iconColor = '#66bb6a',
            onSelect = function()
                local alert = lib.alertDialog({ header = 'Revivir a Todos', content = '¿Revivir a todos los jugadores?', centered = true, cancel = true })
                if alert == 'confirm' then TriggerServerEvent('ari_admin:server:reviveall') end
            end,
        }
    end

    lib.registerContext({ id = 'ari_admin_server', title = AriAdmin.L('menu_server'), menu = 'ari_admin_main', options = options })
    lib.showContext('ari_admin_server')
end

-- ==========================================
-- MENÚ: DASHBOARD
-- ==========================================
function OpenDashboardMenu()
    ESX.TriggerServerCallback("ari_admin:getServerInfo", function(info)
        serverInfo = info
        local options = {}

        local hours = math.floor(info.uptime / 3600)
        local minutes = math.floor((info.uptime % 3600) / 60)
        local uptimeStr = string.format("%dh %dm", hours, minutes)

        table.insert(options, {
            title = AriAdmin.L('dashboard_title'),
            description = string.format(AriAdmin.L('players_online') .. ' | ' .. AriAdmin.L('uptime') .. ' | Memoria: %d MB',
                info.totalPlayers, info.maxPlayers, uptimeStr, info.memory),
            icon = 'chart-line',
            iconColor = '#4fc3f7',
            disabled = true
        })

        if EnhanceDashboard then EnhanceDashboard(options, info) end

        table.insert(options, {
            title = 'Jugadores Online (' .. info.totalPlayers .. ')',
            description = 'Ver todos los jugadores conectados',
            icon = 'users',
            iconColor = '#81c784',
            onSelect = function() OpenOnlinePlayersMenu() end
        })

        table.insert(options, {
            title = 'Recursos Activos (' .. info.activeResources .. ')',
            description = 'Ver y gestionar recursos',
            icon = 'box',
            iconColor = '#ffb74d',
            onSelect = function() OpenResourcesMenu() end
        })

        lib.registerContext({
            id = 'ari_admin_dashboard',
            title = 'Dashboard del Servidor',
            menu = 'ari_admin_server',
            options = options
        })
        lib.showContext('ari_admin_dashboard')
    end)
end

function OpenOnlinePlayersMenu()
    if not serverInfo then return end

    local options = {}
    for _, p in ipairs(serverInfo.players) do
        table.insert(options, {
            title = '[' .. p.id .. '] ' .. p.name,
            description = string.format('Ping: %dms | Job: %s', p.ping, p.job),
            icon = 'user',
            iconColor = '#81c784'
        })
    end

    if #options == 0 then
        table.insert(options, {title = 'No hay jugadores', icon = 'user', disabled = true})
    end

    lib.registerContext({
        id = 'ari_admin_online_players',
        title = 'Jugadores Online',
        menu = 'ari_admin_dashboard',
        options = options
    })
    lib.showContext('ari_admin_online_players')
end

function OpenResourcesMenu()
    if not serverInfo then return end

    local options = {}
    local startedResources = {}
    local stoppedResources = {}

    for _, r in ipairs(serverInfo.resources) do
        if r.state == "started" then
            table.insert(startedResources, r.name)
        else
            table.insert(stoppedResources, r.name)
        end
    end

    table.insert(options, {
        title = 'Recursos Iniciados (' .. #startedResources .. ')',
        description = 'Recursos activos',
        icon = 'play',
        iconColor = '#66bb6a',
        onSelect = function() OpenResourceList(startedResources, "Iniciados") end
    })

    table.insert(options, {
        title = 'Recursos Detenidos (' .. #stoppedResources .. ')',
        description = 'Recursos parados',
        icon = 'stop',
        iconColor = '#ef5350',
        onSelect = function() OpenResourceList(stoppedResources, "Detenidos") end
    })

    lib.registerContext({
        id = 'ari_admin_resources',
        title = 'Recursos del Servidor',
        menu = 'ari_admin_dashboard',
        options = options
    })
    lib.showContext('ari_admin_resources')
end

function OpenResourceList(resourceList, title)
    local options = {}
    for _, name in ipairs(resourceList) do
        table.insert(options, {
            title = name,
            description = 'Click para reiniciar',
            icon = 'rotate',
            iconColor = '#90caf9',
            onSelect = function()
                local alert = lib.alertDialog({
                    header = 'Reiniciar Recurso',
                    content = '¿Reiniciar el recurso: ' .. name .. '?',
                    centered = true,
                    cancel = true
                })
                if alert == 'confirm' then
                    ESX.TriggerServerCallback("ari_admin:restartResource", function(success)
                        if success then
                            lib.notify({title = 'Admin', description = 'Recurso reiniciado: ' .. name, type = 'success'})
                            Wait(2000)
                            OpenDashboardMenu()
                        else
                            lib.notify({title = 'Admin', description = 'Error al reiniciar recurso', type = 'error'})
                        end
                    end, name)
                end
            end
        })
    end

        if #resourceList == 0 then
            table.insert(options, {title = 'No hay recursos', icon = 'box', iconColor = '#90caf9', disabled = true})
        end

    lib.registerContext({
        id = 'ari_admin_resource_list',
        title = title,
        menu = 'ari_admin_resources',
        options = options
    })
    lib.showContext('ari_admin_resource_list')
end

-- ==========================================
-- EVENTO PARA MOSTRAR WARN EN PANTALLA
-- ==========================================
RegisterNetEvent('ari_admin:ShowWarnAlert')
AddEventHandler('ari_admin:ShowWarnAlert', function(reason, currentWarns)
    if Config.UI and Config.UI.NuiWarnOverlay and AriAdminUI and AriAdminUI.Warn then
        AriAdminUI.Warn(
            'ADVERTENCIA DEL STAFF (' .. tostring(currentWarns) .. '/3)',
            reason,
            'Si alcanzas 3 advertencias serás expulsado automáticamente.'
        )
    else
        lib.alertDialog({
            header = 'ADVERTENCIA DEL STAFF (' .. currentWarns .. '/3)',
            content = 'Has recibido una advertencia.\n\n**Motivo:** ' .. reason,
            centered = true,
            cancel = false,
        })
    end
end)

-- Gestión de jugadores: client/players.lua

-- ==========================================
-- MENÚ DE BANLIST (OX_LIB) ACTUALIZADA
-- ==========================================
function OpenBanListMenu()
    ESX.TriggerServerCallback("ari_admin:getBanList", function(bans)
        local options = {}

        if #bans == 0 then
            table.insert(options, {
                title = 'No hay baneos activos',
                icon = 'check-circle',
                iconColor = '#66bb6a',
                disabled = true
            })
        else
            for _, b in ipairs(bans) do
                local timeText = b.time == 0 and "Permanente" or b.time .. " mins restantes"
                
                -- Se ha añadido toda la información detallada al menú
                local description = string.format("Licencia: %s\nDiscord: %s\nIP: %s\nHWID: %s\nMotivo: %s\nTiempo: %s",
                    b.license or "N/A", b.discord or "N/A", b.ip or "N/A", b.hwid or "N/A", b.reason, timeText)

                table.insert(options, {
                    title = b.name or "Desconocido",
                    description = description,
                    icon = 'user-slash',
                    iconColor = '#ef5350',
                    onSelect = function()
                        local alert = lib.alertDialog({
                            header = 'Desbanear Usuario',
                            content = '¿Estás seguro de que quieres desbanear a ' .. (b.name or "Desconocido") .. '?',
                            centered = true,
                            cancel = true
                        })

                        if alert == 'confirm' then
                            -- Utiliza la licencia como objetivo principal para el desbaneo desde el menú
                            TriggerServerEvent("ari_admin:Unban", b.license)
                            lib.notify({title = 'Admin', description = 'Usuario desbaneado con éxito', type = 'success'})
                            OpenBanListMenu()
                        end
                    end
                })
            end
        end

        lib.registerContext({
            id = 'ari_admin_banlist',
            title = 'Usuarios Baneados',
            menu = 'ari_admin_server',
            options = options
        })
        lib.showContext('ari_admin_banlist')
    end)
end

-- ==========================================
-- MENÚ DE CARLIST (OX_LIB)
-- ==========================================
RegisterNetEvent('ari_admin:showCarList')
AddEventHandler('ari_admin:showCarList', function(vehicles, playerName)
    local options = {}

    if #vehicles == 0 then
        table.insert(options, {
            title = 'No tiene vehículos',
            description = 'Este jugador no posee ningún vehículo en propiedad.',
            icon = 'car-side',
            iconColor = '#90caf9',
            disabled = true
        })
    else
        for _, veh in ipairs(vehicles) do
            local state = "Desconocido"
            local iconColor = "#ffffff"

            if veh.stored == 1 or veh.stored == true then
                state = "Garaje: " .. (veh.parking or "General")
                iconColor = "#28a745"
            elseif veh.stored == 0 or veh.stored == false then
                state = "Fuera del Garaje"
                iconColor = "#dc3545"
            elseif veh.stored == 2 then
                state = "Depósito: " .. (veh.pound or "Central")
                iconColor = "#fd7e14"
            end

            local props = json.decode(veh.vehicle)
            local modelName = "Desconocido"
            
            if props and props.model then
                local displayName = GetDisplayNameFromVehicleModel(props.model)
                local labelText = GetLabelText(displayName)
                
                if labelText and labelText ~= "NULL" then
                    modelName = labelText
                elseif displayName and displayName ~= "CARNOTFOUND" then
                    modelName = string.upper(displayName)
                end
            end

            table.insert(options, {
                title = modelName,
                description = 'Matrícula: ' .. veh.plate .. '\n' .. state,
                icon = 'car',
                iconColor = iconColor,
                onSelect = function()
                    lib.setClipboard(veh.plate)
                    lib.notify({
                        title = 'Matrícula Copiada',
                        description = 'Matrícula copiada: ' .. veh.plate,
                        type = 'success'
                    })
                end
            })
        end
    end

    lib.registerContext({
        id = 'ari_admin_carlist_menu',
        title = 'Garaje de ' .. playerName,
        options = options
    })

    lib.showContext('ari_admin_carlist_menu')
end)

-- ==========================================
-- LÓGICA DE HERRAMIENTAS NUEVAS
-- ==========================================
function CopyCoords()
    local coords = GetEntityCoords(PlayerPedId())
    local heading = GetEntityHeading(PlayerPedId())
    local coordString = string.format("vector4(%.2f, %.2f, %.2f, %.2f)", coords.x, coords.y, coords.z, heading)
    lib.setClipboard(coordString)
    lib.notify({title = 'Copiado', description = 'Coordenadas copiadas al portapapeles:\n' .. coordString, type = 'success'})
end

function ToggleVanish()
    isVanished = not isVanished
    SetEntityVisible(PlayerPedId(), not isVanished, false)
    if isVanished then
        lib.notify({title = 'Admin', description = 'Te has vuelto invisible', type = 'success'})
    else
        lib.notify({title = 'Admin', description = 'Vuelves a ser visible', type = 'error'})
    end
end

function FastTP(x, y, z)
    SetEntityCoords(PlayerPedId(), x, y, z, false, false, false, false)
    lib.notify({title = 'Admin', description = 'Teletransportado con éxito', type = 'success'})
end

function MaxVehicle()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 then
        SetVehicleModKit(veh, 0)
        SetVehicleMod(veh, 11, 3, false) -- Motor
        SetVehicleMod(veh, 12, 2, false) -- Frenos
        SetVehicleMod(veh, 13, 2, false) -- Transmisión
        ToggleVehicleMod(veh, 18, true)  -- Turbo
        lib.notify({title = 'Admin', description = 'Vehículo mejorado al máximo', type = 'success'})
    else
        lib.notify({title = 'Admin', description = 'Debes estar en un vehículo', type = 'error'})
    end
end

function ClearVehiclesInRadius()
    local coords = GetEntityCoords(PlayerPedId())
    local vehicles = ESX.Game.GetVehiclesInArea(coords, 50.0)
    local count = 0
    for i=1, #vehicles, 1 do
        local veh = vehicles[i]
        if IsVehicleSeatFree(veh, -1) then
            ESX.Game.DeleteVehicle(veh)
            count = count + 1
        end
    end
    lib.notify({title = 'Admin', description = 'Se han borrado ' .. count .. ' vehículos cercanos', type = 'success'})
end

-- ==========================================
-- LÓGICA EXISTENTE (Noclip, ESP, Spectate...)
-- ==========================================
function ToggleNoclip()
    noclipActive = not noclipActive
    local ped = PlayerPedId()

    if noclipActive then
        noclipEntity = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped
        SetEntityCollision(noclipEntity, false, false)
        FreezeEntityPosition(noclipEntity, true)
        SetEntityVisible(noclipEntity, false, false)
        SetEntityInvincible(noclipEntity, true)
        lib.notify({title = 'Admin', description = 'Noclip Activado. \nApunta con la cámara y usa WASD.', type = 'success'})
    else
        SetEntityCollision(noclipEntity, true, true)
        FreezeEntityPosition(noclipEntity, false)
        if not isVanished then SetEntityVisible(noclipEntity, true, false) end
        SetEntityInvincible(noclipEntity, false)
        noclipEntity = nil
        lib.notify({title = 'Admin', description = 'Noclip Desactivado', type = 'error'})
    end
end

function DrawText3D(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.35, 0.35) SetTextFont(4) SetTextProportional(1)
        SetTextColour(255, 255, 255, 255) SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextEdge(2, 0, 0, 0, 150) SetTextDropShadow() SetTextOutline()
        SetTextEntry("STRING") SetTextCentre(1) AddTextComponentString(text) DrawText(_x, _y)
    end
end

function ToggleNames()
    showNames = not showNames
    if showNames then lib.notify({title = 'Admin', description = 'ESP Activado', type = 'success'})
    else lib.notify({title = 'Admin', description = 'ESP Desactivado', type = 'error'}) end
end

-- Bucle principal (ESP, Noclip, Spectate)
Citizen.CreateThread(function()
    while true do
        local sleep = 1000

        if showNames then
            sleep = 0
            local myCoords = GetEntityCoords(PlayerPedId())
            for _, player in ipairs(GetActivePlayers()) do
                local targetPed = GetPlayerPed(player)
                if targetPed ~= PlayerPedId() then
                    local targetCoords = GetEntityCoords(targetPed)
                    local distance = #(myCoords - targetCoords)
                    if distance < 100.0 then
                        local serverId = GetPlayerServerId(player)
                        local playerName = GetPlayerName(player)
                        local health = GetEntityHealth(targetPed)
                        local armor = GetPedArmour(targetPed)
                        health = math.floor((health - 100) / 100 * 100)
                        if health < 0 then health = 0 end

                        local infoText = string.format("[%d] %s | HP: %d%% | ARM: %d%% | %.0fm",
                            serverId, playerName, health, armor, distance)
                        DrawText3D(targetCoords.x, targetCoords.y, targetCoords.z + 1.2, infoText)
                    end
                end
            end
        end

        if showCoordsHUD then
            sleep = 0
            local coords = GetEntityCoords(PlayerPedId())
            local heading = GetEntityHeading(PlayerPedId())
            local fps = math.floor(1 / GetFrameTime())

            local hudText = string.format("X: %.2f | Y: %.2f | Z: %.2f\nH: %.0f | FPS: %d",
                coords.x, coords.y, coords.z, heading, fps)

            SetTextScale(0.35, 0.35)
            SetTextFont(4)
            SetTextColour(255, 255, 255, 255)
            SetTextOutline()
            SetTextEntry("STRING")
            AddTextComponentString(hudText)
            EndTextCommandDisplayText(0.01, 0.98)
        end

        if noclipActive and noclipEntity then
            sleep = 0
            local currentSpeed = noclipSpeed
            if IsControlJustPressed(0, 14) then noclipSpeed = noclipSpeed + 0.5 end 
            if IsControlJustPressed(0, 15) then noclipSpeed = math.max(0.1, noclipSpeed - 0.5) end
            if IsControlPressed(0, 21) then currentSpeed = currentSpeed * 3.0 end
            if IsControlPressed(0, 36) then currentSpeed = currentSpeed / 3.0 end

            local coords = GetEntityCoords(noclipEntity)
            local camRot = GetGameplayCamRot(2)
            local pitch, heading = math.rad(camRot.x), math.rad(camRot.z)
            local camDir = vector3(-math.sin(heading) * math.cos(pitch), math.cos(heading) * math.cos(pitch), math.sin(pitch))
            local rightDir = vector3(math.cos(heading), math.sin(heading), 0.0)

            local newPos = coords
            if IsControlPressed(0, 32) then newPos = newPos + (camDir * currentSpeed) end 
            if IsControlPressed(0, 33) then newPos = newPos - (camDir * currentSpeed) end 
            if IsControlPressed(0, 34) then newPos = newPos - (rightDir * currentSpeed) end 
            if IsControlPressed(0, 35) then newPos = newPos + (rightDir * currentSpeed) end 

            SetEntityHeading(noclipEntity, camRot.z)
            SetEntityCoordsNoOffset(noclipEntity, newPos.x, newPos.y, newPos.z, true, true, true)
        end

        if isSpectating then
            sleep = 0
            if IsControlJustPressed(0, 322) then ToggleSpectate(playerID) end
        end

        Citizen.Wait(sleep)
    end
end)

-- Utilidades
function TeleportToWaypoint()
    local WaypointHandle = GetFirstBlipInfoId(8)
    if DoesBlipExist(WaypointHandle) then
        local waypointCoords = GetBlipInfoIdCoord(WaypointHandle)
        for height = 1, 1000 do
            SetPedCoordsKeepVehicle(PlayerPedId(), waypointCoords["x"], waypointCoords["y"], height + 0.0)
            local foundGround, zPos = GetGroundZFor_3dCoord(waypointCoords["x"], waypointCoords["y"], height + 0.0)
            if foundGround then
                SetPedCoordsKeepVehicle(PlayerPedId(), waypointCoords["x"], waypointCoords["y"], height + 0.0)
                break
            end
            Citizen.Wait(5)
        end
        lib.notify({title = 'Admin', description = 'TP completado', type = 'success'})
    else
        lib.notify({title = 'Admin', description = 'No tienes marcador', type = 'error'})
    end
end

function SpawnVehicle(model)
    local coords = GetEntityCoords(PlayerPedId())
    ESX.Game.SpawnVehicle(model, vector3(coords.x + 2.0, coords.y, coords.z), 0.0, function(vehicle)
        if DoesEntityExist(vehicle) then
            lib.notify({title = 'Admin', description = 'Spawneado: '..model, type = 'success'})
            TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
        else
            lib.notify({title = 'Admin', description = 'Modelo inválido', type = 'error'})
        end
    end)
end

function FixVehicle()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 then
        SetVehicleFixed(veh) SetVehicleDirtLevel(veh, 0.0)
        lib.notify({title = 'Admin', description = 'Vehículo Reparado', type = 'success'})
    end
end

function DeleteVehicle()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then veh = ESX.Game.GetClosestVehicle(GetEntityCoords(ped)) end
    if veh ~= 0 then
        ESX.Game.DeleteVehicle(veh)
        lib.notify({title = 'Admin', description = 'Vehículo Borrado', type = 'success'})
    end
end

function ToggleSpectate(target)
    local targetPed = GetPlayerPed(GetPlayerFromServerId(target))
    if targetPed == PlayerPedId() then return lib.notify({title = 'Admin', description = 'No puedes espectearte a ti mismo', type = 'error'}) end

    isSpectating = not isSpectating
    if isSpectating then
        DoScreenFadeOut(500) Wait(500)
        local tx, ty, tz = table.unpack(GetEntityCoords(targetPed, false))
        RequestCollisionAtCoord(tx, ty, tz)
        NetworkSetInSpectatorMode(true, targetPed)
        DoScreenFadeIn(500)
        lib.notify({title = 'Admin', description = 'Especteando. Pulsa Retroceso para salir.', type = 'info'})
        playerID = target
    else
        DoScreenFadeOut(500) Wait(500)
        NetworkSetInSpectatorMode(false, PlayerPedId())
        DoScreenFadeIn(500)
        playerID = nil
    end
end

-- Eventos de Servidor (God, Freeze)
RegisterNetEvent('ari_admin:Freeze')
AddEventHandler('ari_admin:Freeze', function()
    frozen = not frozen
    FreezeEntityPosition(PlayerPedId(), frozen)

    if frozen then
        lib.notify({title = 'Admin', description = 'Has sido congelado', type = 'error'})

        if not freezeEffect then
            freezeEffect = CreateObject(`prop_ice_cube_01`, GetEntityCoords(PlayerPedId()), false, false, false)
            SetEntityVisible(freezeEffect, true, false)
            SetEntityCollision(freezeEffect, false, false)
            AttachEntityToEntity(freezeEffect, PlayerPedId(), GetPedBoneIndex(PlayerPedId(), 31086), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 0, true)
        end
    else
        if freezeEffect then
            DeleteEntity(freezeEffect)
            freezeEffect = nil
        end
        lib.notify({title = 'Admin', description = 'Has sido descongelado', type = 'success'})
    end
end)

RegisterNetEvent('ari_admin:FreezePlayer')
AddEventHandler('ari_admin:FreezePlayer', function(targetId, shouldFreeze)
    local targetPed = GetPlayerPed(GetPlayerFromServerId(targetId))
    if targetPed then
        FreezeEntityPosition(targetPed, shouldFreeze)
    end
end)

local hasGodmode = false
RegisterNetEvent('ari_admin:God')
AddEventHandler('ari_admin:God', function()
    hasGodmode = not hasGodmode
    SetEntityInvincible(PlayerPedId(), hasGodmode)
    if hasGodmode then lib.notify({title = 'Admin', description = 'Godmode Activado', type = 'success'})
    else lib.notify({title = 'Admin', description = 'Godmode Desactivado', type = 'error'}) end
end)

-- ==========================================
-- MENÚ DE VEHÍCULOS DEL JUGADOR
-- ==========================================
function OpenPlayerVehiclesMenu(player, vehicles)
    local options = {}

    if #vehicles == 0 then
            table.insert(options, {
                title = 'No tiene vehículos',
                icon = 'car',
                iconColor = '#90caf9',
                disabled = true
            })
    else
        for _, veh in ipairs(vehicles) do
            local state = "Desconocido"
            if veh.stored == 1 or veh.stored == true then
                state = "Garaje: " .. (veh.parking or "General")
            elseif veh.stored == 0 or veh.stored == false then
                state = "Fuera del Garaje"
            elseif veh.stored == 2 then
                state = "Depósito"
            end

            local props = json.decode(veh.vehicle)
            local modelName = "Desconocido"

            if props and props.model then
                local displayName = GetDisplayNameFromVehicleModel(props.model)
                local labelText = GetLabelText(displayName)

                if labelText and labelText ~= "NULL" then
                    modelName = labelText
                elseif displayName and displayName ~= "CARNOTFOUND" then
                    modelName = string.upper(displayName)
                end
            end

            local vehOption = {
                title = modelName,
                description = 'Matrícula: ' .. veh.plate .. '\n' .. state,
                icon = 'car',
                iconColor = '#90caf9',
            }

            if AriAdminClient.HasPerm('CanSpawnVehicle') then
                vehOption.onSelect = function()
                    lib.registerContext({
                        id = 'ari_admin_vehicle_actions',
                        title = veh.plate,
                        menu = 'ari_admin_player_vehicles',
                        options = {
                            {
                                title = AriAdmin.L('delete_vehicle'),
                                description = 'Elimina de owned_vehicles / ari_garage',
                                icon = 'trash',
                                iconColor = '#ef5350',
                                onSelect = function()
                                    if not AriAdminClient.ConfirmDestructive(AriAdmin.L('delete_vehicle'), veh.plate) then return end
                                    TriggerServerEvent('ari_admin:server:deleteVehicle', player.identifier, veh.plate)
                                end,
                            },
                        },
                    })
                    lib.showContext('ari_admin_vehicle_actions')
                end
            end

            table.insert(options, vehOption)
        end
    end

    lib.registerContext({
        id = 'ari_admin_player_vehicles',
        title = 'Vehículos de ' .. player.name,
        menu = player.profileMenuId or ('ari_admin_player_profile_' .. player.playerid),
        options = options
    })
    lib.showContext('ari_admin_player_vehicles')
end

-- ==========================================
-- MENÚ DE INVENTARIO DEL JUGADOR
-- ==========================================
function OpenPlayerInventoryMenu(player, data)
    if not data then
        lib.notify({title = 'Error', description = 'No se pudo cargar el inventario', type = 'error'})
        return
    end

    local options = {}

    table.insert(options, {
        title = 'Dinero',
        description = string.format('Efectivo: $%d | Banco: $%d', data.money.cash, data.money.bank),
        icon = 'coins',
        iconColor = '#66bb6a',
        disabled = true
    })

    if #data.loadout > 0 then
        table.insert(options, {
            title = 'Armas (' .. #data.loadout .. ')',
            description = 'Ver armas del jugador',
            icon = 'gun',
            iconColor = '#ef5350',
            onSelect = function() OpenPlayerWeaponsMenu(player, data.loadout) end
        })
    end

    if #data.inventory > 0 then
        local invOptions = {}
        for _, item in ipairs(data.inventory) do
            table.insert(invOptions, {
                title = item.label or item.name,
                description = 'Cantidad: ' .. item.count,
                icon = 'cube',
                iconColor = '#90caf9'
            })
        end

        lib.registerContext({
            id = 'ari_admin_player_inventory_items',
            title = 'Inventario de ' .. player.name,
            menu = player.profileMenuId or ('ari_admin_player_profile_' .. player.playerid),
            options = invOptions
        })
        lib.showContext('ari_admin_player_inventory_items')
    else
        table.insert(options, {
            title = 'Inventario vacío',
            icon = 'box',
            iconColor = '#90caf9',
            disabled = true
        })
    end

    lib.registerContext({
        id = 'ari_admin_player_inventory',
        title = 'Inventario de ' .. player.name,
        menu = player.profileMenuId or ('ari_admin_player_profile_' .. player.playerid),
        options = options
    })
    lib.showContext('ari_admin_player_inventory')
end

function OpenPlayerWeaponsMenu(player, weapons)
    local options = {}

    for _, weapon in ipairs(weapons) do
        table.insert(options, {
            title = weapon.label or weapon.name,
            description = 'Munición: ' .. weapon.ammo,
            icon = 'gun'
        })
    end

    lib.registerContext({
        id = 'ari_admin_player_weapons',
        title = 'Armas de ' .. player.name,
        menu = 'ari_admin_player_inventory',
        options = options
    })
    lib.showContext('ari_admin_player_weapons')
end

-- Comando /admin y keybind en client/client.lua