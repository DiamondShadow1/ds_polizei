-- Waffen-Datenbank für die Ballistik im Labor
-- name = ox_inventory-/GTA-Waffenname, label = Anzeige, caliber = Munition
Weapons = {}

local list = {
    { 'WEAPON_PISTOL',          'Pistole',                   '9 mm' },
    { 'WEAPON_PISTOL_MK2',      'Pistole Mk II',             '9 mm' },
    { 'WEAPON_COMBATPISTOL',    'Dienstpistole',             '9 mm' },
    { 'WEAPON_APPISTOL',        'AP-Pistole',                '9 mm' },
    { 'WEAPON_STUNGUN',         'Taser',                     'Taser-Kartusche' },
    { 'WEAPON_PISTOL50',        'Pistole .50',               '.50 AE' },
    { 'WEAPON_SNSPISTOL',       'SNS-Pistole',               '.380 ACP' },
    { 'WEAPON_SNSPISTOL_MK2',   'SNS-Pistole Mk II',         '.380 ACP' },
    { 'WEAPON_HEAVYPISTOL',     'Schwere Pistole',           '.45 ACP' },
    { 'WEAPON_VINTAGEPISTOL',   'Vintage-Pistole',           '7,65 mm' },
    { 'WEAPON_CERAMICPISTOL',   'Keramikpistole',            '9 mm' },
    { 'WEAPON_REVOLVER',        'Schwerer Revolver',         '.44 Magnum' },
    { 'WEAPON_REVOLVER_MK2',    'Schwerer Revolver Mk II',   '.44 Magnum' },
    { 'WEAPON_DOUBLEACTION',    'Double-Action-Revolver',    '.38 Special' },
    { 'WEAPON_NAVYREVOLVER',    'Navy-Revolver',             '.36 Kugel' },
    { 'WEAPON_MACHINEPISTOL',   'Maschinenpistole',          '9 mm' },
    { 'WEAPON_MICROSMG',        'Micro-MP',                  '9 mm' },
    { 'WEAPON_MINISMG',         'Mini-MP',                   '9 mm' },
    { 'WEAPON_SMG',             'MP',                        '9 mm' },
    { 'WEAPON_SMG_MK2',         'MP Mk II',                  '9 mm' },
    { 'WEAPON_COMBATPDW',       'Kampf-PDW',                 '9 mm' },
    { 'WEAPON_ASSAULTSMG',      'Sturm-MP',                  '5,7 mm' },
    { 'WEAPON_GUSENBERG',       'Gusenberg',                 '.45 ACP' },
    { 'WEAPON_ASSAULTRIFLE',    'Sturmgewehr',               '7,62 × 39 mm' },
    { 'WEAPON_ASSAULTRIFLE_MK2','Sturmgewehr Mk II',         '7,62 × 39 mm' },
    { 'WEAPON_CARBINERIFLE',    'Karabiner',                 '5,56 × 45 mm' },
    { 'WEAPON_CARBINERIFLE_MK2','Karabiner Mk II',           '5,56 × 45 mm' },
    { 'WEAPON_ADVANCEDRIFLE',   'Fortschrittsgewehr',        '5,56 × 45 mm' },
    { 'WEAPON_SPECIALCARBINE',  'Spezialkarabiner',          '5,56 × 45 mm' },
    { 'WEAPON_SPECIALCARBINE_MK2','Spezialkarabiner Mk II',  '5,56 × 45 mm' },
    { 'WEAPON_BULLPUPRIFLE',    'Bullpup-Gewehr',            '5,56 × 45 mm' },
    { 'WEAPON_COMPACTRIFLE',    'Kompaktgewehr',             '7,62 × 39 mm' },
    { 'WEAPON_MILITARYRIFLE',   'Militärgewehr',             '5,56 × 45 mm' },
    { 'WEAPON_HEAVYRIFLE',      'Schweres Gewehr',           '7,62 × 51 mm' },
    { 'WEAPON_TACTICALRIFLE',   'Dienstkarabiner',           '5,56 × 45 mm' },
    { 'WEAPON_MG',              'MG',                        '7,62 × 51 mm' },
    { 'WEAPON_COMBATMG',        'Kampf-MG',                  '7,62 × 51 mm' },
    { 'WEAPON_PUMPSHOTGUN',     'Pump-Schrotflinte',         'Kaliber 12' },
    { 'WEAPON_PUMPSHOTGUN_MK2', 'Pump-Schrotflinte Mk II',   'Kaliber 12' },
    { 'WEAPON_SAWNOFFSHOTGUN',  'Abgesägte Schrotflinte',    'Kaliber 12' },
    { 'WEAPON_ASSAULTSHOTGUN',  'Sturm-Schrotflinte',        'Kaliber 12' },
    { 'WEAPON_BULLPUPSHOTGUN',  'Bullpup-Schrotflinte',      'Kaliber 12' },
    { 'WEAPON_HEAVYSHOTGUN',    'Schwere Schrotflinte',      'Kaliber 12' },
    { 'WEAPON_DBSHOTGUN',       'Doppelläufige Schrotflinte','Kaliber 12' },
    { 'WEAPON_COMBATSHOTGUN',   'Kampf-Schrotflinte',        'Kaliber 12' },
    { 'WEAPON_SNIPERRIFLE',     'Scharfschützengewehr',      '7,62 × 51 mm' },
    { 'WEAPON_HEAVYSNIPER',     'Schweres Scharfschützengewehr', '.50 BMG' },
    { 'WEAPON_MARKSMANRIFLE',   'Präzisionsgewehr',          '7,62 × 51 mm' },
    { 'WEAPON_MUSKET',          'Muskete',                   'Bleikugel' },
}

-- Hashes können signed oder unsigned ankommen – immer auf 0..2^32-1 normalisieren
local function norm(h)
    h = math.tointeger(h) or 0
    return h % 4294967296
end

for _, w in ipairs(list) do
    Weapons[norm(GetHashKey(w[1]))] = { name = w[1], label = w[2], caliber = w[3] }
end

function GetWeaponInfo(hashOrName)
    local hash = type(hashOrName) == 'string' and GetHashKey(hashOrName:upper()) or hashOrName
    return Weapons[norm(hash)] or { name = 'UNBEKANNT', label = 'Unbekannte Schusswaffe', caliber = 'unbekanntes Kaliber' }
end
