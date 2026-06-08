AriAdmin = AriAdmin or {}

function AriAdmin.IsAdmin(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end
    for _, group in ipairs(Config.HighPermissions or {}) do
        if xPlayer.getGroup() == group then return true end
    end
    return false
end

CreateThread(function()
    MySQL.ready(function()
        pcall(function() MySQL.query.await('ALTER TABLE bans ADD COLUMN IF NOT EXISTS steam VARCHAR(255) DEFAULT NULL') end)
        for _, idx in ipairs({
            'CREATE INDEX IF NOT EXISTS idx_bans_ip ON bans (ip)',
            'CREATE INDEX IF NOT EXISTS idx_bans_discord ON bans (discord)',
            'CREATE INDEX IF NOT EXISTS idx_bans_hwid ON bans (hwid)',
            'CREATE INDEX IF NOT EXISTS idx_bans_steam ON bans (steam)',
        }) do
            pcall(function() MySQL.query.await(idx) end)
        end
    end)
end)

-- Carga de jobs en una sola query (sin N+1)
local jobList = {}
CreateThread(function()
    MySQL.ready(function()
        local jobs = MySQL.query.await('SELECT j.name, j.label, g.grade, g.label AS grade_label FROM jobs j LEFT JOIN job_grades g ON g.job_name = j.name ORDER BY j.name, g.grade') or {}
        local map = {}
        for _, row in ipairs(jobs) do
            if not map[row.name] then
                map[row.name] = { name = row.name, label = row.label, ranks = {} }
            end
            if row.grade ~= nil then
                map[row.name].ranks[#map[row.name].ranks + 1] = { grade = row.grade, label = row.grade_label }
            end
        end
        for _, job in pairs(map) do
            jobList[#jobList + 1] = job
        end
        AriAdmin.Jobs = jobList
    end)
end)

lib.callback.register('ari_admin:getJobsFixed', function()
    return jobList
end)

lib.callback.register('ari_admin:getDashboardStats', function(source)
    if not AriAdmin.IsAdmin(source) then return nil end
    local pending = MySQL.scalar.await("SELECT COUNT(*) FROM ari_reports WHERE status = 'Pendiente'") or 0
    local bans = MySQL.scalar.await('SELECT COUNT(*) FROM bans') or 0
    local onDuty = 0
    for _ in pairs(AriAdmin.Duty and AriAdmin.Duty.staff or {}) do onDuty = onDuty + 1 end
    return { pendingReports = pending, activeBans = bans, onDuty = onDuty }
end)

lib.callback.register('ari_admin:searchOffline', function(source, query)
    if not AriAdmin.IsAdmin(source) then return {} end
    if not query or #query < 3 then return {} end
    query = '%' .. query:gsub('%%', ''):gsub('_', '') .. '%'
    return MySQL.query.await('SELECT identifier, firstname, lastname, `group` FROM users WHERE identifier LIKE ? OR CONCAT(firstname, " ", lastname) LIKE ? LIMIT 15', { query, query }) or {}
end)

RegisterNetEvent('ari_admin:server:deleteVehicle', function(identifier, plate)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not AriAdmin.HasPerm(xPlayer.getGroup(), 'CanSpawnVehicle') then return end
    if not identifier or not plate then return end

    plate = string.upper(plate)
    MySQL.query('DELETE FROM owned_vehicles WHERE owner = ? AND plate = ?', { identifier, plate }, function(result)
        local ok = result and result.affectedRows and result.affectedRows > 0
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Admin',
            description = ok and AriAdmin.L('vehicle_deleted') or 'No encontrado',
            type = ok and 'success' or 'error'
        })
        if ok and AriAdmin.Audit and AriAdmin.Audit.Log then
            AriAdmin.Audit.Log(src, 'DELETE_VEHICLE', identifier, plate)
        end
    end)
end)