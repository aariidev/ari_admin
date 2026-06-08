-- Menú admin 100% NUI — sin registro visual en ox_lib

AriAdminUI = AriAdminUI or {}
AriAdminUI.menuRegistry = AriAdminUI.menuRegistry or {}
AriAdminUI.menuStack = AriAdminUI.menuStack or {}
AriAdminUI.menuOpen = false

local useCyberMenu = Config.UI and Config.UI.CyberpunkMenu ~= false and Config.UI.CyberpunkEnabled ~= false
local useOxFallback = Config.UI and Config.UI.UseOxLibFallback == true

local origRegister = lib.registerContext
local origShow = lib.showContext

function AriAdminUI.RegisterMenu(data)
    if data and data.id then
        AriAdminUI.menuRegistry[data.id] = data
    end
end

local function buildNuiItems(options)
    local items = {}
    for i, opt in ipairs(options or {}) do
        items[#items + 1] = {
            index = i,
            title = opt.title or '—',
            description = opt.description or '',
            icon = opt.icon or 'circle',
            color = opt.iconColor or '#00f0ff',
            disabled = opt.disabled == true,
            submenu = opt.menu,
        }
    end
    return items
end

local function buildBreadcrumbs()
    local crumbs = {}
    for _, id in ipairs(AriAdminUI.menuStack) do
        local data = AriAdminUI.menuRegistry[id]
        if data then
            crumbs[#crumbs + 1] = {
                id = id,
                title = data.title or id,
            }
        end
    end
    return crumbs
end

function AriAdminUI.ShowMenuId(id, animate)
    local data = AriAdminUI.menuRegistry[id]
    if not data then
        if useOxFallback then
            return origShow(id)
        end
        print(('[ari_admin] Menú no registrado: %s'):format(tostring(id)))
        return
    end

    AriAdminUI.menuOpen = true
    if AriAdminUI.UpdateFocus then
        AriAdminUI.UpdateFocus()
    else
        SetNuiFocus(true, true)
    end

    SendNUIMessage({
        action = 'openMenu',
        data = {
            id = id,
            title = data.title or 'ARI ADMIN',
            tag = 'SYS_PANEL',
            parent = data.menu,
            canBack = data.menu ~= nil or #AriAdminUI.menuStack > 1,
            breadcrumbs = buildBreadcrumbs(),
            items = buildNuiItems(data.options),
            backdropOpacity = (Config.UI and Config.UI.MenuBackdropOpacity) or 0.12,
            animate = animate ~= false,
        },
    })
end

function AriAdminUI.PushMenu(id)
    for i = #AriAdminUI.menuStack, 1, -1 do
        if AriAdminUI.menuStack[i] == id then
            table.remove(AriAdminUI.menuStack, i)
            break
        end
    end
    AriAdminUI.menuStack[#AriAdminUI.menuStack + 1] = id
end

function AriAdminUI.CloseMenu()
    AriAdminUI.menuStack = {}
    AriAdminUI.menuOpen = false
    if AriAdminUI.UpdateFocus then
        AriAdminUI.UpdateFocus()
    else
        SetNuiFocus(false, false)
    end
    SendNUIMessage({ action = 'closeMenu' })
end

function AriAdminUI.NavigateBack()
    if #AriAdminUI.menuStack <= 1 then
        local current = AriAdminUI.menuRegistry[AriAdminUI.menuStack[1]]
        if current and current.menu then
            table.remove(AriAdminUI.menuStack)
            AriAdminUI.PushMenu(current.menu)
            return AriAdminUI.ShowMenuId(current.menu)
        end
        return AriAdminUI.CloseMenu()
    end

    table.remove(AriAdminUI.menuStack)
    local prevId = AriAdminUI.menuStack[#AriAdminUI.menuStack]
    if prevId then
        return AriAdminUI.ShowMenuId(prevId)
    end
    AriAdminUI.CloseMenu()
end

function AriAdminUI.NavigateToBreadcrumb(targetId)
    if not targetId or #AriAdminUI.menuStack == 0 then return end

    local idx = nil
    for i, id in ipairs(AriAdminUI.menuStack) do
        if id == targetId then
            idx = i
            break
        end
    end

    if not idx then return end

    while #AriAdminUI.menuStack > idx do
        table.remove(AriAdminUI.menuStack)
    end

    AriAdminUI.ShowMenuId(targetId)
end

lib.registerContext = function(data)
    AriAdminUI.RegisterMenu(data)
    if useCyberMenu and not useOxFallback then
        return
    end
    return origRegister(data)
end

lib.showContext = function(id)
    if not useCyberMenu then
        return origShow(id)
    end
    AriAdminUI.PushMenu(id)
    return AriAdminUI.ShowMenuId(id)
end

RegisterNUICallback('menuSelect', function(body, cb)
    local menuId = AriAdminUI.menuStack[#AriAdminUI.menuStack]
    local menu = menuId and AriAdminUI.menuRegistry[menuId]
    local idx = body and tonumber(body.index)
    local opt = menu and idx and menu.options[idx]

    if not opt or opt.disabled then
        cb('ok')
        return
    end

    if opt.menu then
        AriAdminUI.PushMenu(opt.menu)
        AriAdminUI.ShowMenuId(opt.menu)
        cb('ok')
        return
    end

    if opt.onSelect then
        CreateThread(function()
            local ok, err = pcall(opt.onSelect)
            if not ok then
                print(('[ari_admin] Error en acción de menú: %s'):format(err))
            end
        end)
    end

    cb('ok')
end)

RegisterNUICallback('menuBack', function(_, cb)
    AriAdminUI.NavigateBack()
    cb('ok')
end)

RegisterNUICallback('menuBreadcrumb', function(body, cb)
    if body and body.id then
        AriAdminUI.NavigateToBreadcrumb(body.id)
    end
    cb('ok')
end)

RegisterNUICallback('menuClose', function(_, cb)
    AriAdminUI.CloseMenu()
    cb('ok')
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        AriAdminUI.CloseMenu()
        if AriAdminUI.ResolveDialog then
            AriAdminUI.ResolveDialog(nil)
        end
    end
end)