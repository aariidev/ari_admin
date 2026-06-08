vehicleModelList = vehicleModelList or {}
AriAdminClient = AriAdminClient or { onDuty = false }

if not DrawText3D then
    function DrawText3D(x, y, z, text)
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(true)
        SetTextColour(0, 240, 255, 215)
        SetTextOutline()
        SetTextCentre(true)
        SetDrawOrigin(x, y, z, 0)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(0.0, 0.0)
        ClearDrawOrigin()
    end
end

CreateThread(function()
    local raw = LoadResourceFile(GetCurrentResourceName(), Config.VehicleDataFile or 'data/vehicles.json')
    if not raw then return end
    local data = json.decode(raw)
    if not data or not data.categories then return end
    for _, cat in ipairs(data.categories) do
        if cat.vehicles then
            for _, v in ipairs(cat.vehicles) do
                vehicleModelList[#vehicleModelList + 1] = {
                    value = v.model,
                    label = ('[%s] %s'):format(cat.label or cat.id or '?', v.label or v.model),
                }
            end
        end
    end
end)

function AriAdminClient.HasPerm(perm)
    return AriAdmin.HasPerm(AriAdmin.GetGroup(), perm)
end

function AriAdminClient.ConfirmDestructive(header, content)
    local a = lib.alertDialog({ header = header, content = content, centered = true, cancel = true })
    if a ~= 'confirm' then return false end
    local b = lib.alertDialog({
        header = AriAdmin.L('confirm_destructive_2'),
        content = AriAdmin.L('reason_required') .. '\n\n' .. (content or ''),
        centered = true,
        cancel = true,
    })
    return b == 'confirm'
end

function AriAdminClient.RequireReason(title)
    local input = lib.inputDialog(title, {
        { type = 'input', label = AriAdmin.L('reason_required'), required = true, min = 3 },
    })
    return input and input[1] or nil
end

RegisterNetEvent('ari_admin:client:setDuty', function(state)
    AriAdminClient.onDuty = state == true
    lib.notify({
        title = 'Admin',
        description = state and AriAdmin.L('duty_on') or AriAdmin.L('duty_off'),
        type = state and 'success' or 'inform',
    })
end)

CreateThread(function()
    while true do
        if AriAdminClient.onDuty and Config.Duty and Config.Duty.ShowTag then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            DrawText3D(coords.x, coords.y, coords.z + 1.0, Config.Duty.TagText or '[STAFF]')
            Wait(0)
        else
            Wait(1000)
        end
    end
end)