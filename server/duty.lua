AriAdmin = AriAdmin or {}
AriAdmin.Duty = AriAdmin.Duty or { staff = {} }

RegisterNetEvent('ari_admin:server:toggleDuty', function(state)
    local src = source
    if not AriAdmin.IsAdmin(src) then return end

    if state then
        AriAdmin.Duty.staff[src] = GetPlayerName(src)
        TriggerClientEvent('ari_admin:client:setDuty', src, true)
    else
        AriAdmin.Duty.staff[src] = nil
        TriggerClientEvent('ari_admin:client:setDuty', src, false)
    end

    if AriAdmin.Audit and AriAdmin.Audit.Log then
        AriAdmin.Audit.Log(src, state and 'DUTY_ON' or 'DUTY_OFF', nil, nil)
    end
end)

AddEventHandler('playerDropped', function()
    AriAdmin.Duty.staff[source] = nil
end)

lib.callback.register('ari_admin:getOnDutyStaff', function(source)
    if not AriAdmin.IsAdmin(source) then return {} end
    local list = {}
    for id, name in pairs(AriAdmin.Duty.staff) do
        list[#list + 1] = { id = id, name = name }
    end
    return list
end)