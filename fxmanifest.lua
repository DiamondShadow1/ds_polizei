fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'ds_polizei'
author 'DiamondShadow'
description 'Polizei-System (Redwater County): Desktop-MDT, Leitstelle, Forensik-Labor mit Fingerabdrücken, Blitzer & Laserpistole, Stempeluhr, Funkgerät, Live-Map, Justizvollzug (Jail), Wachen-TV'
version '5.4.0'

shared_scripts {
    'shared/inventar_bridge.lua',
    '@ox_lib/init.lua',
    'config.lua',
    'config_ermittlung.lua',
    'config_streife.lua',
    'shared/weapons.lua',
    'shared/locale.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/bridge.lua',
    'server/main.lua',
    'server/gesetze.lua',
    'server/duty.lua',
    'server/mdt.lua',
    'server/dispatch.lua',
    'server/partner.lua',
    'server/evidence.lua',
    'server/extra.lua',
    'server/bodycam.lua',
    'server/apps2.lua',
    'server/docs.lua',
    'server/erm_tatorte.lua',
    'server/erm_k9.lua',
    'server/erm_funkzelle.lua',
    'server/files.lua',
    'server/forensik.lua',
    'server/radar.lua',
    'server/waffenkammer.lua',
    'server/garage.lua',
    'server/voice.lua',
    'server/gps.lua',
    'server/spind.lua',
    'server/jail.lua',
    'server/tv.lua',
    'server/interaction.lua',
    'server/skyphone.lua',
    'server/puls.lua',
    'server/akten.lua',
    'server/streife.lua',
}

client_scripts {
    'client/bridge.lua',
    'client/main.lua',
    'client/duty.lua',
    'client/voice.lua',
    'client/radio.lua',
    'client/dispatch.lua',
    'client/evidence.lua',
    'client/anpr.lua',
    'client/bodycam.lua',
    'client/docs.lua',
    'client/erm_zeugen.lua',
    'client/erm_k9.lua',
    'client/erm_funkzelle.lua',
    'client/forensik.lua',
    'client/radar.lua',
    'client/waffenkammer.lua',
    'client/garage.lua',
    'client/gps.lua',
    'client/spind.lua',
    'client/jail.lua',
    'client/tv.lua',
    'client/interaction.lua',
    'client/puls.lua',
    'client/streife.lua',
    'client/heli.lua',
    'client/akademie.lua',
}

ui_page 'html/index.html'

files {
    'locales/*.json',
    'html/index.html',
    'html/tv.html',
    'html/css/*.css',
    'html/js/*.js',
    'html/img/*.*',
    'html/img/map/*.json',
    'html/img/map/*/*.*',
    'html/vendor/fontawesome/css/*.css',
    'html/vendor/fontawesome/webfonts/*.*',
    'html/vendor/fonts/*.woff2',
    'html/vendor/three/*.js',
}

-- Cfx Asset Escrow: diese Dateien bleiben für Käufer lesbar und editierbar, alle anderen .lua werden verschlüsselt.
-- (HTML/JS/CSS der Oberfläche kann Escrow grundsätzlich nicht verschlüsseln.)
escrow_ignore {
    'config.lua',
    'config_ermittlung.lua',
    'config_streife.lua',
    'shared/weapons.lua',
    'server/bridge.lua',
    'client/bridge.lua',
}

dependencies {
    'es_extended',
    'oxmysql',
    'ox_lib',
}
