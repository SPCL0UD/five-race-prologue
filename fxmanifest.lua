fx_version 'cerulean'
game 'gta5'

author 'Tu Nombre'
description 'Sistema de Prólogo para WS Framework'
version '1.0.0'

client_scripts {
    'client/main.lua',
    'client/modules/intro.lua',
    'client/modules/lamar.lua',
    'client/modules/car_robbery.lua',
    'client/modules/lscustom.lua',
    'client/modules/race.lua',
    'client/modules/dialogue.lua',  -- Añadido el módulo de diálogo
    'ws_character_creator/client/main.lua'  -- Módulo del creador de personajes
}

server_scripts {
    'server/main.lua',
    'ws_character_creator/server/main.lua'  -- Servidor del creador de personajes
}

ui_page 'ui/html/index.html'

files {
    -- Archivos de la UI principal
    'ui/html/index.html',
    'ui/html/css/style.css',
    'ui/html/js/main.js',
    'ui/html/assets/*.png',
    'ui/html/assets/*.mp3',
    
    -- Archivos del sistema de diálogo
    'ui/html/dialogue.html',
    'ui/html/css/dialogue.css',
    'ui/html/js/dialogue.js',
    
    -- Archivos del creador de personajes
    'ws_character_creator/ui/index.html',
    'ws_character_creator/ui/css/style.css',
    'ws_character_creator/ui/js/script.js',
    'ws_character_creator/ui/assets/*.png',
    'ws_character_creator/ui/assets/*.ttf',
    'ws_character_creator/ui/assets/*.woff',
    'ws_character_creator/ui/assets/*.woff2'
}

dependencies {
    'ws-framework',
    'skinchanger',
    'esx_skin'
}

lua54 'yes'

loadscreen 'ui/html/index.html'
loadscreen_manual_shutdown 'yes'

server_exports {
    'HasCompletedPrologue',
    'GetCharacterData',
    'SaveCharacterData'
}

server_export 'HasCompletedPrologue'
server_export 'GetCharacterData'
server_export 'SaveCharacterData'