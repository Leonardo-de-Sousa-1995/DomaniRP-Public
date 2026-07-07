fx_version 'cerulean'


game 'gta5'
lua54 'yes'

name 'domani_staffpanel'
author 'Domani Roleplay + ChatGPT'
description 'Painel Staff Domani adaptado para Qbox/QBX Core'
version '2.0.0-qbox'

ui_page 'html/index.html'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_core',
    'ox_inventory',
    'domani_admin',
    'MugShotBase64',
}

server_exports {
    'GetCitySeconds',
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}
