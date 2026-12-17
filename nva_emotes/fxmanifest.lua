fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nva_emotes'
author 'NVA Studio'
description 'Lightweight Standalone Emote, Prop & Shared Animation Menu powered by nva_lib'
version '1.0.0'

dependency 'nva_lib'

shared_scripts {
    'config.lua',
    'data/emotes.lua',
    'data/dpemotes.lua',
    'data/custom_emotes.lua',
}

client_scripts {
    '@nva_lib/imports/menu.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

escrow_ignore {
    'config.lua',
    'data/*.lua',
    'stream/**/*',
}