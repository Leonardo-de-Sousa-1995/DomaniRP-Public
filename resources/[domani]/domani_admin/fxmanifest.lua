fx_version 'cerulean'


game 'gta5'
lua54 'yes'

name 'domani_admin'
description 'Sistema administrativo Domani RP para Qbox'
version '1.0.0'

ui_page 'html/info_panel/index.html'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
    'shared/ranks.lua',
    'config/adv.lua',
    'config/ban.lua',
    'config/staff.lua',
    'config/groups_menu.lua',
    'config/streamer.lua',
    'config/security.lua',
    'config/wall.lua',
    'config/whitelist.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/info_panel.lua',
    'client/adv_menu.lua',
    'client/adv_prison.lua',
    'client/ban_menu.lua',
    'client/staff_menu.lua',
    'client/groups_menu.lua',
    'client/citizenid_menu.lua',
    'client/uncuff.lua',
    'client/tuning.lua',
    'client/noclip.lua',
    'client/blips_names.lua',
    'client/coords.lua',
    'client/inventory_bridge.lua',
}

files {
    'config/*.lua',
    'server/*.lua',
    'html/info_panel/index.html',
    'html/info_panel/style.css',
    'html/info_panel/script.js',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_core',
    'ox_inventory',
}

server_exports {
    'IsStreamerLiveProtected',
    'HasStreamerRole',
    'GetStaffRankLevel',
    'GetStaffRankKey',
    'HasStaffPerm',
    'RequireStaff',
    'CheckRateLimit',
    'GuardEvent',
    'LogExploit',
    'RequirePlayer',
    'ReportSuspect',
    'GetSuspects',
    'IsWhitelistStaffBypass',
    'BuildWhitelistConnectingMessage',
    'BuildWhitelistDenyMessage',
}
