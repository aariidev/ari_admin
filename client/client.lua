isAriDev = false

CreateThread(function()
    isAriDev = lib.callback.await('ari_admin:isDev', 100) == true
end)

RegisterCommand('report', function()
    local input = lib.inputDialog('Enviar Reporte', {
        { type = 'select', label = 'Tipo de Reporte', options = {
            { value = 'DM', label = 'Reportar DM / AntiRol' },
            { value = 'Bug', label = 'Reportar un Bug' },
            { value = 'Duda', label = 'Duda general' },
        }, required = true },
        { type = 'textarea', label = 'Describe tu situación', required = true, min = 10, max = 300 },
    })

    if input then
        lib.notify({ title = 'Enviando...', description = 'Procesando tu reporte y tomando captura de evidencia.', type = 'info' })
        TriggerServerEvent('ari_admin:server:initReport', input[1], input[2])
    end
end, false)

RegisterNetEvent('ari_admin:client:requestPhoto', function(url, tipo, mensaje)
    exports['screenshot-basic']:requestScreenshotUpload(url, Config.Fields[Config.UploadMethod], function(data)
        local result = json.decode(data)
        local imageUrl = ''
        if result and result.attachments and result.attachments[1] then
            imageUrl = result.attachments[1].url
        elseif result and result.url then
            imageUrl = result.url
        end
        TriggerServerEvent('ari_admin:server:completeReport', tipo, mensaje, imageUrl)
    end)
end)

function openReportDetails(rep)
    local options = {
        { title = 'Enviado por: ' .. rep.name .. ' (ID: ' .. rep.player .. ')', description = 'Tipo: ' .. rep.type, icon = 'user', iconColor = '#4fc3f7', disabled = true },
        { title = 'Mensaje', description = rep.message, icon = 'comment', iconColor = '#90caf9', disabled = true },
        { title = 'Estado: ' .. rep.status, description = 'Atendido por: ' .. (rep.assigned or '-'), icon = 'info-circle', iconColor = rep.status == 'Pendiente' and '#ffa726' or '#66bb6a', disabled = true },
    }

    if rep.photo and rep.photo ~= '' then
        table.insert(options, {
            title = AriAdmin.L('view_evidence'),
            description = rep.photo,
            icon = 'camera',
            iconColor = '#4fc3f7',
            onSelect = function()
                lib.setClipboard(rep.photo)
                lib.alertDialog({
                    header = AriAdmin.L('view_evidence'),
                    content = 'URL copiada al portapapeles.\n\n' .. rep.photo,
                    centered = true,
                })
            end,
        })
    end

    if AriAdminClient.HasPerm('CanTeleport') then
        table.insert(options, { title = 'Ir hacia el jugador', icon = 'arrow-right', iconColor = '#4fc3f7', onSelect = function() TriggerServerEvent('ari_admin:server:goto', rep.player) end })
    end

    if rep.status == 'Pendiente' then
        table.insert(options, { title = AriAdmin.L('report_in_progress'), icon = 'hourglass-half', iconColor = '#ffa726', onSelect = function() TriggerServerEvent('ari_admin:server:manageReport', rep.id, 'in_progress') end })
        table.insert(options, { title = 'Aceptar Reporte', icon = 'check', iconColor = '#66bb6a', onSelect = function() TriggerServerEvent('ari_admin:server:manageReport', rep.id, 'accept') end })
    end

    table.insert(options, { title = 'Borrar Reporte', icon = 'trash', iconColor = '#ef5350', onSelect = function() TriggerServerEvent('ari_admin:server:manageReport', rep.id, 'delete') end })

    lib.registerContext({ id = 'admin_report_details', title = 'Reporte #' .. rep.id, menu = 'admin_reports_list', options = options })
    lib.showContext('admin_report_details')
end

function openReportsList()
    local reports = lib.callback.await('ari_admin:getReports', 500) or {}
    local options = {}

    if #reports == 0 then
        options[1] = { title = 'No hay reportes activos', icon = 'check-double' }
    else
        for _, rep in ipairs(reports) do
            options[#options + 1] = {
                title = '[' .. rep.type .. '] ' .. rep.name,
                description = 'Estado: ' .. rep.status,
                icon = rep.status == 'Pendiente' and 'bell' or 'clock',
                onSelect = function() openReportDetails(rep) end,
            }
        end
    end

    lib.registerContext({ id = 'admin_reports_list', title = AriAdmin.L('menu_reports'), menu = 'ari_admin_main', options = options })
    lib.showContext('admin_reports_list')
end

function openDevPanel()
    if not isAriDev then return end

    lib.registerContext({
        id = 'admin_ari_dev_menu',
        title = 'Panel de Desarrollador',
        menu = 'ari_admin_main',
        options = {
            {
                title = 'Banear por IP',
                icon = 'network-wired',
                iconColor = '#ef5350',
                onSelect = function()
                    local i = lib.inputDialog('IP Ban', { { type = 'number', label = 'ID' }, { type = 'input', label = 'Razón' } })
                    if i then TriggerServerEvent('ari_admin:server:ipBan', i[1], i[2]) end
                end,
            },
            {
                title = 'Expulsión Global',
                description = 'Kick a TODOS los jugadores del servidor',
                icon = 'skull-crossbones',
                iconColor = '#d32f2f',
                onSelect = function()
                    local a = lib.alertDialog({ header = 'CUIDADO', content = '¿Expulsar a TODOS?', cancel = true })
                    if a == 'confirm' then TriggerServerEvent('ari_admin:server:emergencyKick') end
                end,
            },
            { title = 'Recargar Panel', icon = 'sync', iconColor = '#90caf9', onSelect = function() ExecuteCommand('ensure ari_admin') end },
        },
    })
    lib.showContext('admin_ari_dev_menu')
end

RegisterCommand('admin', function()
    if not AriAdmin.CanOpenPanel() then
        return lib.notify({ title = 'Admin', description = AriAdmin.L('access_denied'), type = 'error' })
    end
    if Config.UI and Config.UI.PanelPulseOnOpen and Config.UI.CyberpunkMenu ~= false and AriAdminUI and AriAdminUI.PanelPulse then
        AriAdminUI.PanelPulse()
    end
    OpenAdminMainMenu()
end, false)

RegisterKeyMapping('admin', 'Abrir panel Ari Admin', 'keyboard', Config.Keybind or 'F12')