fx_version 'cerulean'
game 'gta5'

author 'Ari'
description 'Ari Admin Panel — Cyberpunk NUI Menu v4.2.4'
version '4.2.4'

lua54 'yes'

ui_page 'ui/index.html'

shared_scripts {
    '@es_extended/imports.lua',
    '@ox_lib/init.lua',
    'config.lua',
    'config/settings.lua',
    'shared/permissions.lua',
    'shared/locale.lua',
    'locales/es.lua',
    'locales/en.lua',
}

client_scripts {
    'client/ui.lua',
    'client/nui_dialog.lua',
    'client/nui_menu.lua',
    'client/bootstrap.lua',
    'client/main.lua',
    'client/players.lua',
    'client/menus_extra.lua',
    'client/client.lua',
    'client/ari_admin_sync.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/bootstrap.lua',
    'server/audit.lua',
    'server/notes.lua',
    'server/duty.lua',
    'server/announce.lua',
    'server/main.lua',
    'server/server.lua',
    'server/ari_admin_sync.lua',
}

files {
    'data/vehicles.json',
    'ui/index.html',
    'ui/style.css',
    'ui/script.js',
}

dependencies {
    'ox_lib',
    'es_extended',
    'chat',
}