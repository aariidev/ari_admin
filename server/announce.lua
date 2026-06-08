AriAdmin = AriAdmin or {}
AriAdmin.Announce = AriAdmin.Announce or {}

local CHAT_CANDIDATES = { 'ari_okokChat', 'ari_okokchat' }

local function resolveChatResource()
    local configured = Config.Announce and Config.Announce.ChatResource
    if configured and GetResourceState(configured) == 'started' then
        return configured
    end
    for _, name in ipairs(CHAT_CANDIDATES) do
        if GetResourceState(name) == 'started' then
            return name
        end
    end
    return nil
end

local function sendViaOkokExports(message)
    local chatRes = resolveChatResource()
    if not chatRes then return false end

    local ok1, r1 = pcall(function()
        return exports[chatRes]:ServerAnnouncement(message)
    end)
    if ok1 and r1 == true then return true end

    local ok2, r2 = pcall(function()
        return exports[chatRes]:BroadcastServerAnnouncement(message)
    end)
    if ok2 and r2 == true then return true end

    local ok, payload = pcall(function()
        return exports[chatRes]:BuildAnnouncementPayload(message)
    end)

    if ok and payload then
        if GetResourceState('chat') == 'started' then
            local sent = pcall(function()
                exports.chat:addMessage(-1, payload)
            end)
            if sent then return true end
        end
        TriggerClientEvent('okokChat:client:DisplayChatMessage', -1, payload)
        return true
    end

    return false
end

function AriAdmin.Announce.Global(src, message)
    message = message and tostring(message):match('^%s*(.-)%s*$') or ''
    if message == '' then return false end

    local adminName = 'Administración'
    if src and src > 0 then
        local xPlayer = ESX.GetPlayerFromId(src)
        adminName = xPlayer and xPlayer.getName() or GetPlayerName(src) or adminName
    end

    local cfg = Config.Announce or {}
    local sent = false

    if cfg.UseOkokChat ~= false then
        sent = sendViaOkokExports(message)
    end

    if not sent then
        local label = cfg.ChatLabel or 'SERVIDOR'
        local fallback = {
            template = '<div class="chat-message server-msg"><i class="fas fa-exclamation-circle" style="vertical-align: middle;"></i> <span style="vertical-align: middle;"><b><span style="color: #cc3d3d;">[' .. label .. ']</span>&nbsp;<span class="time">{1}</span></b></span><div class="message">{0}</div></div>',
            args = { message, os.date('%H:%M') },
        }
        if GetResourceState('chat') == 'started' then
            pcall(function() exports.chat:addMessage(-1, fallback) end)
        else
            TriggerClientEvent('chat:addMessage', -1, fallback)
        end
        sent = true
    end

    if cfg.NuiOverlay ~= false then
        TriggerClientEvent('ari_admin:client:nuiAnnouncement', -1, {
            title = cfg.NuiTitle or 'TRANSMISIÓN DEL SISTEMA',
            message = message,
            author = adminName,
            duration = cfg.Duration or 9000,
        })
    end

    return sent
end