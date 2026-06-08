-- Menús extendidos: dashboard, offline, audit, notes, duty, TPs dinámicos

function OpenQuickTeleportsMenu()
    local options = {}
    for _, tp in ipairs(Config.QuickTeleports or {}) do
        options[#options + 1] = {
            title = tp.label,
            icon = tp.icon or 'location-dot',
            iconColor = '#4fc3f7',
            onSelect = function()
                FastTP(tp.coords.x, tp.coords.y, tp.coords.z)
            end,
        }
    end
    lib.registerContext({ id = 'ari_admin_tps_dynamic', title = AriAdmin.L('menu_tps'), menu = 'ari_admin_main', options = options })
    lib.showContext('ari_admin_tps_dynamic')
end

function OpenAuditMenu()
    if not AriAdminClient.HasPerm('CanKick') then return end
    local rows = lib.callback.await('ari_admin:getAuditLog', false) or {}
    local options = {}
    if #rows == 0 then
        options[1] = { title = AriAdmin.L('audit_empty'), icon = 'clock', disabled = true }
    else
        for _, row in ipairs(rows) do
            options[#options + 1] = {
                title = row.action,
                description = ('%s → %s\n%s'):format(row.admin_name, row.target ~= '' and row.target or '-', row.details or ''),
                icon = 'list',
                disabled = true,
            }
        end
    end
    lib.registerContext({ id = 'ari_admin_audit', title = AriAdmin.L('audit_title'), menu = 'ari_admin_main', options = options })
    lib.showContext('ari_admin_audit')
end

function OpenOfflineMenu()
    if not AriAdminClient.HasPerm('CanBanTemp') and not AriAdminClient.HasPerm('CanBanPerm') then return end
    lib.registerContext({
        id = 'ari_admin_offline',
        title = AriAdmin.L('menu_offline'),
        menu = 'ari_admin_main',
        options = {
            {
                title = AriAdmin.L('offline_search'),
                icon = 'magnifying-glass',
                onSelect = function()
                    local input = lib.inputDialog('Offline', { { type = 'input', label = 'License / nombre', required = true, min = 3 } })
                    if not input then return end
                    local results = lib.callback.await('ari_admin:searchOffline', false, input[1]) or {}
                    local opts = {}
                    for _, u in ipairs(results) do
                        opts[#opts + 1] = {
                            title = (u.firstname or '') .. ' ' .. (u.lastname or ''),
                            description = u.identifier,
                            icon = 'user',
                            onSelect = function() OpenOfflineActions(u) end,
                        }
                    end
                    if #opts == 0 then opts[1] = { title = AriAdmin.L('no_results'), disabled = true } end
                    lib.registerContext({ id = 'ari_admin_offline_results', title = 'Resultados', menu = 'ari_admin_offline', options = opts })
                    lib.showContext('ari_admin_offline_results')
                end,
            },
            {
                title = AriAdmin.L('offline_ban'),
                icon = 'ban',
                iconColor = '#ef5350',
                onSelect = function()
                    local input = lib.inputDialog('Ban offline', {
                        { type = 'input', label = 'license:/discord:/ip:/hwid:', required = true },
                        { type = 'number', label = 'Minutos (0=perm)', required = true },
                        { type = 'input', label = AriAdmin.L('reason_required'), required = true },
                    })
                    if input then ExecuteCommand(('banoffline %s %s %s'):format(input[1], input[2], input[3])) end
                end,
            },
        },
    })
    lib.showContext('ari_admin_offline')
end

function OpenOfflineActions(user)
    lib.registerContext({
        id = 'ari_admin_offline_user',
        title = user.identifier,
        menu = 'ari_admin_offline_results',
        options = {
            { title = AriAdmin.L('note_view'), icon = 'note-sticky', onSelect = function() OpenNotesMenu(user.identifier, user.firstname) end },
            {
                title = AriAdmin.L('offline_ban'),
                icon = 'ban',
                onSelect = function()
                    local reason = AriAdminClient.RequireReason('Ban offline')
                    if reason then ExecuteCommand(('banoffline %s 0 %s'):format(user.identifier, reason)) end
                end,
            },
        },
    })
    lib.showContext('ari_admin_offline_user')
end

function OpenNotesMenu(license, playerName)
    local notes = lib.callback.await('ari_admin:getNotes', false, license) or {}
    local options = {
        {
            title = AriAdmin.L('note_add'),
            icon = 'plus',
            onSelect = function()
                local input = lib.inputDialog('Nota', { { type = 'textarea', label = 'Nota', required = true, min = 3 } })
                if input then TriggerServerEvent('ari_admin:server:addNote', license, playerName, input[1]) end
            end,
        },
    }
    for _, n in ipairs(notes) do
        options[#options + 1] = {
            title = n.note,
            description = ('%s — %s'):format(n.admin_name, n.created_at or ''),
            icon = 'note-sticky',
            disabled = true,
        }
    end
    lib.registerContext({ id = 'ari_admin_notes', title = AriAdmin.L('menu_notes'), menu = 'ari_admin_main', options = options })
    lib.showContext('ari_admin_notes')
end

function OpenDutyToggle()
    TriggerServerEvent('ari_admin:server:toggleDuty', not AriAdminClient.onDuty)
end

function EnhanceDashboard(options, info)
    local stats = lib.callback.await('ari_admin:getDashboardStats', false) or {}
    table.insert(options, 1, {
        title = AriAdmin.L('reports_pending', stats.pendingReports or 0),
        description = AriAdmin.L('bans_active', stats.activeBans or 0) .. ' | Staff en servicio: ' .. (stats.onDuty or 0),
        icon = 'chart-pie',
        iconColor = '#4fc3f7',
        disabled = true,
    })
end