fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'domani_pausemenu'
description 'Domani Roleplay — Pause Menu premium NUI'
author 'Domani RP'
version '2.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/css/style.css',
    'html/js/app.js',
    'html/assets/**/*',
}

dependencies {
    'ox_lib',
    'qbx_core',
}
