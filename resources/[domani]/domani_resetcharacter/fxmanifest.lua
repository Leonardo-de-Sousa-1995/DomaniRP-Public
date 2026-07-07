fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'domani_resetcharacter'
description 'Liberação administrativa para refazer personagem no creator — Domani Roleplay'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/bridge.lua',
    'server/main.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
}

dependencies {
    'ox_lib',
    'qbx_core',
    'domani_admin',
}
