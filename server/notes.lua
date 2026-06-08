AriAdmin = AriAdmin or {}
AriAdmin.Notes = AriAdmin.Notes or {}

local function ensureTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `admin_notes` (
            `id` INT AUTO_INCREMENT PRIMARY KEY,
            `license` VARCHAR(128) NOT NULL,
            `player_name` VARCHAR(128) DEFAULT NULL,
            `admin_name` VARCHAR(128) NOT NULL,
            `note` TEXT NOT NULL,
            `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX `idx_license` (`license`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
end

CreateThread(function()
    MySQL.ready(ensureTable)
end)

lib.callback.register('ari_admin:getNotes', function(source, license)
    if not AriAdmin.IsAdmin(source) then return {} end
    if not license or license == '' then return {} end
    return MySQL.query.await('SELECT * FROM admin_notes WHERE license = ? ORDER BY id DESC LIMIT 30', { license }) or {}
end)

RegisterNetEvent('ari_admin:server:addNote', function(license, playerName, note)
    local src = source
    if not AriAdmin.IsAdmin(src) then return end
    if not license or not note or note == '' then return end

    local xPlayer = ESX.GetPlayerFromId(src)
    MySQL.insert('INSERT INTO admin_notes (license, player_name, admin_name, note) VALUES (?, ?, ?, ?)',
        { license, playerName or 'Desconocido', xPlayer and xPlayer.getName() or 'Admin', note })

    if AriAdmin.Audit and AriAdmin.Audit.Log then
        AriAdmin.Audit.Log(src, 'ADD_NOTE', license, note)
    end
end)

RegisterNetEvent('ari_admin:server:deleteNote', function(noteId)
    local src = source
    if not AriAdmin.IsAdmin(src) then return end
    MySQL.query('DELETE FROM admin_notes WHERE id = ?', { noteId })
end)