fx_version 'cerulean'


game 'gta5'
lua54 'yes'

name 'domani_sidejobs'
description 'Bicos temporários — renda extra sem trocar emprego principal'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
    'config.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

dependencies {
    'ox_lib',
    'qbx_core',
    'ox_target',
}
