-- Domani Roleplay Loadscreen — Qbox/QBX (standalone NUI)

fx_version 'cerulean'


game 'gta5'
lua54 'yes'

name 'domani_loading'
author 'Domani Roleplay'
description 'Loadscreen cinematográfica Domani RP'
version '1.0.0'

loadscreen 'index.html'
loadscreen_cursor 'yes'
loadscreen_manual_shutdown 'yes'

client_script 'client/client.lua'

files {
    'index.html',
    'config.js',
    'css/style.css',
    'js/index.js',
    'music.mp3',
    'assets/*',
}
