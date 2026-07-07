fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'domani_domination'
description 'Sistema de dominação de território por gangues — Domani Roleplay'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

server_scripts {
    'server/bridge.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
}

dependencies {
    'ox_lib',
}
