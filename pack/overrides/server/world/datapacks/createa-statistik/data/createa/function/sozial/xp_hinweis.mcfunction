# in /trigger statistik: wie viele Level die Ueberstunden wert sind (nur ab 3 min Guthaben)
scoreboard players operation @s cs_tmp = @s cs_soz_konto
scoreboard players operation @s cs_tmp /= #3600 cs_tmp
execute store result storage createa:xp max int 1 run scoreboard players get @s cs_tmp
function createa:sozial/xp_hinweis_text with storage createa:xp
