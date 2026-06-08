-- Diálogos y notificaciones propios (sustituyen ox_lib cuando CyberpunkMenu está activo)

AriAdminUI = AriAdminUI or {}
AriAdminUI.dialogOpen = false
AriAdminUI.pendingDialog = nil

local useCyberUI = Config.UI and Config.UI.CyberpunkMenu ~= false and Config.UI.CyberpunkEnabled ~= false
local useOxFallback = Config.UI and Config.UI.UseOxLibFallback == true

local origInput = lib.inputDialog
local origAlert = lib.alertDialog
local origNotify = lib.notify

local function normalizeFields(rows)
    local fields = {}
    for i, row in ipairs(rows or {}) do
        if type(row) == 'string' then
            fields[#fields + 1] = {
                type = 'input',
                label = row,
                required = false,
            }
        elseif type(row) == 'table' then
            local field = {
                type = row.type or 'input',
                label = row.label or ('Campo ' .. i),
                description = row.description or '',
                placeholder = row.placeholder or '',
                required = row.required == true,
                default = row.default,
                min = row.min,
                max = row.max,
                password = row.password == true,
            }

            if field.type == 'select' or field.type == 'multi-select' then
                local options = {}
                for _, opt in ipairs(row.options or {}) do
                    if type(opt) == 'table' then
                        options[#options + 1] = {
                            value = tostring(opt.value ~= nil and opt.value or opt.label or ''),
                            label = opt.label or tostring(opt.value or ''),
                        }
                    else
                        options[#options + 1] = {
                            value = tostring(opt),
                            label = tostring(opt),
                        }
                    end
                end
                field.options = options
                field.searchable = row.searchable == true
            end

            fields[#fields + 1] = field
        end
    end
    return fields
end

function AriAdminUI.UpdateFocus()
    if AriAdminUI.dialogOpen or AriAdminUI.menuOpen or AriAdminUI.warnOpen then
        SetNuiFocus(true, true)
    else
        SetNuiFocus(false, false)
    end
end

function AriAdminUI.ResolveDialog(result)
    local pending = AriAdminUI.pendingDialog
    AriAdminUI.pendingDialog = nil
    AriAdminUI.dialogOpen = false
    AriAdminUI.UpdateFocus()

    if pending and pending.promise then
        pending.promise:resolve(result)
    end
end

function AriAdminUI.OpenInputDialog(heading, rows, options)
    local p = promise.new()
    AriAdminUI.pendingDialog = { type = 'input', promise = p }
    AriAdminUI.dialogOpen = true
    AriAdminUI.UpdateFocus()

    SendNUIMessage({
        action = 'openInput',
        data = {
            heading = heading or 'Entrada',
            fields = normalizeFields(rows),
            allowCancel = options and options.allowCancel ~= false,
        },
    })

    return Citizen.Await(p)
end

function AriAdminUI.OpenAlertDialog(data)
    local p = promise.new()
    AriAdminUI.pendingDialog = { type = 'alert', promise = p }
    AriAdminUI.dialogOpen = true
    AriAdminUI.UpdateFocus()

    SendNUIMessage({
        action = 'openAlert',
        data = {
            header = data.header or data.title or 'Confirmar',
            content = data.content or data.description or '',
            cancel = data.cancel ~= false,
            labels = data.labels or {},
        },
    })

    return Citizen.Await(p)
end

function AriAdminUI.ShowNotify(data)
    if not useCyberUI then
        return origNotify(data)
    end

    SendNUIMessage({
        action = 'notify',
        data = {
            title = data.title or 'Admin',
            description = data.description or '',
            type = data.type or 'inform',
            duration = data.duration or 4500,
        },
    })
end

if useCyberUI then
    lib.inputDialog = function(heading, rows, options)
        if useOxFallback then
            return origInput(heading, rows, options)
        end
        return AriAdminUI.OpenInputDialog(heading, rows, options)
    end

    lib.alertDialog = function(data)
        if useOxFallback then
            return origAlert(data)
        end
        return AriAdminUI.OpenAlertDialog(data)
    end

    lib.notify = function(data)
        return AriAdminUI.ShowNotify(data)
    end
end

RegisterNUICallback('dialogSubmit', function(body, cb)
    if AriAdminUI.pendingDialog and AriAdminUI.pendingDialog.type == 'input' then
        AriAdminUI.ResolveDialog(body and body.values or nil)
    end
    cb('ok')
end)

RegisterNUICallback('dialogConfirm', function(_, cb)
    if AriAdminUI.pendingDialog and AriAdminUI.pendingDialog.type == 'alert' then
        AriAdminUI.ResolveDialog('confirm')
    end
    cb('ok')
end)

RegisterNUICallback('dialogCancel', function(_, cb)
    if AriAdminUI.pendingDialog then
        if AriAdminUI.pendingDialog.type == 'alert' then
            AriAdminUI.ResolveDialog('cancel')
        else
            AriAdminUI.ResolveDialog(nil)
        end
    end
    cb('ok')
end)

RegisterNUICallback('dialogClose', function(_, cb)
    if AriAdminUI.pendingDialog then
        if AriAdminUI.pendingDialog.type == 'alert' then
            AriAdminUI.ResolveDialog('cancel')
        else
            AriAdminUI.ResolveDialog(nil)
        end
    end
    cb('ok')
end)