AriAdmin = AriAdmin or {}

function AriAdmin.HasPerm(group, perm)
    if not group or not Config or not Config.Perms or not Config.Perms[group] then
        return false
    end
    return Config.Perms[group][perm] == true
end

function AriAdmin.GetGroup()
    if not ESX or not ESX.GetPlayerData then return 'user' end
    local data = ESX.GetPlayerData()
    return data and data.group or 'user'
end

function AriAdmin.CanOpenPanel()
    local group = AriAdmin.GetGroup()
    if not Config or not Config.HighPermissions then return false end
    for i = 1, #Config.HighPermissions do
        if Config.HighPermissions[i] == group then
            return true
        end
    end
    return false
end