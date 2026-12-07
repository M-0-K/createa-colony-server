# Fortschritt der laufenden Stunde als eigene Bossbar fuer @s
execute store result storage createa:tmp id int 1 run scoreboard players get @s cs_id
scoreboard players operation @s cs_tmp = @s cs_sozial
scoreboard players operation @s cs_tmp %= #72000 cs_tmp
scoreboard players operation @s cs_tmp /= #1200 cs_tmp
execute store result storage createa:tmp min int 1 run scoreboard players get @s cs_tmp
data modify storage createa:tmp farbe set value "green"
data modify storage createa:tmp text set value "⏱ Sozialdienst"
execute if score @s cs_afk matches 120.. run data modify storage createa:tmp farbe set value "yellow"
execute if score @s cs_afk matches 120.. run data modify storage createa:tmp text set value "⏸ Sozialdienst pausiert (AFK)"
function createa:sozial/bossbar_setzen with storage createa:tmp
