AriAdmin = AriAdmin or {}
AriAdmin.Audit = AriAdmin.Audit or {}

local function ensureTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `admin_audit_log` (
            `id` INT AUTO_INCREMENT PRIMARY KEY,
            `admin_name` VARCHAR(128) NOT NULL,
            `admin_license` VARCHAR(128) DEFAULT NULL,
            `action` VARCHAR(64) NOT NULL,
            `target` VARCHAR(128) DEFAULT NULL,
            `details` TEXT,
            `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX `idx_created` (`created_at`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
end

CreateThread(function()
    MySQL.ready(ensureTable)
end)

function AriAdmin.Audit.Log(adminSrc, action, target, details)
    local adminName = adminSrc == 0 and 'Consola' or (GetPlayerName(adminSrc) or 'Desconocido')
    local license = nil
    if adminSrc ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(adminSrc)
        if xPlayer then license = xPlayer.identifier end
    end

    local maxEntries = (Config.Audit and Config.Audit.MaxEntries) or 50
    MySQL.insert('INSERT INTO admin_audit_log (admin_name, admin_license, action, target, details) VALUES (?, ?, ?, ?, ?)',
        { adminName, license, action, target or '', details or '' })

    MySQL.query('DELETE FROM admin_audit_log WHERE id NOT IN (SELECT id FROM (SELECT id FROM admin_audit_log ORDER BY id DESC LIMIT ?) t)', { maxEntries })
end

lib.callback.register('ari_admin:getAuditLog', function(source)
    if not AriAdmin.IsAdmin(source) then return {} end
    local limit = (Config.Audit and Config.Audit.DisplayLimit) or 50
    return MySQL.query.await('SELECT * FROM admin_audit_log ORDER BY id DESC LIMIT ?', { limit }) or {}
end)