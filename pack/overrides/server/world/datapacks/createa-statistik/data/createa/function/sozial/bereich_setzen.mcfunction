# Dorfbereich ueber zwei gegenueberliegende Ecken setzen (Oberwelt, Hoehe egal), z. B.
# /function createa:sozial/bereich_setzen {x1:-730,z1:-1469,x2:-570,z2:-1309}
$scoreboard players set #x1 cs_tmp $(x1)
$scoreboard players set #x2 cs_tmp $(x2)
$scoreboard players set #z1 cs_tmp $(z1)
$scoreboard players set #z2 cs_tmp $(z2)
scoreboard players operation #xa cs_tmp = #x1 cs_tmp
scoreboard players operation #xa cs_tmp < #x2 cs_tmp
scoreboard players operation #xb cs_tmp = #x1 cs_tmp
scoreboard players operation #xb cs_tmp > #x2 cs_tmp
scoreboard players operation #za cs_tmp = #z1 cs_tmp
scoreboard players operation #za cs_tmp < #z2 cs_tmp
scoreboard players operation #zb cs_tmp = #z1 cs_tmp
scoreboard players operation #zb cs_tmp > #z2 cs_tmp
scoreboard players operation #dx cs_tmp = #xb cs_tmp
scoreboard players operation #dx cs_tmp -= #xa cs_tmp
scoreboard players operation #dz cs_tmp = #zb cs_tmp
scoreboard players operation #dz cs_tmp -= #za cs_tmp
execute store result storage createa:sozial bereich.x int 1 run scoreboard players get #xa cs_tmp
execute store result storage createa:sozial bereich.z int 1 run scoreboard players get #za cs_tmp
execute store result storage createa:sozial bereich.x2 int 1 run scoreboard players get #xb cs_tmp
execute store result storage createa:sozial bereich.z2 int 1 run scoreboard players get #zb cs_tmp
execute store result storage createa:sozial bereich.dx int 1 run scoreboard players get #dx cs_tmp
execute store result storage createa:sozial bereich.dz int 1 run scoreboard players get #dz cs_tmp
function createa:sozial/bereich_zeigen with storage createa:sozial bereich
