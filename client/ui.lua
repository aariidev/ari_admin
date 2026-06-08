AriAdminUI = AriAdminUI or { enabled = Config.UI and Config.UI.CyberpunkEnabled ~= false }

local function nuiSend(action, data)
    if not AriAdminUI.enabled then return end
    SendNUIMessage({ action = action, data = data or {} })
end

function AriAdminUI.PanelPulse()
    nuiSend('panelPulse')
end

function AriAdminUI.Announcement(data)
    nuiSend('announcement', data)
end

function AriAdminUI.Warn(title, reason, count)
    AriAdminUI.warnOpen = true
    if AriAdminUI.UpdateFocus then
        AriAdminUI.UpdateFocus()
    else
        SetNuiFocus(true, true)
    end
    nuiSend('warn', {
        title = title,
        reason = reason,
        count = count,
    })
end

RegisterNetEvent('ari_admin:client:nuiAnnouncement', function(data)
    AriAdminUI.Announcement(data)
end)

RegisterNUICallback('warnClosed', function(_, cb)
    AriAdminUI.warnOpen = false
    if AriAdminUI.UpdateFocus then
        AriAdminUI.UpdateFocus()
    elseif not AriAdminUI.menuOpen and not AriAdminUI.dialogOpen then
        SetNuiFocus(false, false)
    end
    cb('ok')
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        SendNUIMessage({ action = 'hideAll' })
        SetNuiFocus(false, false)
    end
end)