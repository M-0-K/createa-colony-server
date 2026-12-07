# /trigger xp [set N]: Sozial-Ueberstunden gegen Erfahrungslevel tauschen, 3 min (3600 Ticks) = 1 Level
# Getauscht wird nur Guthaben ueber null; "geleistet" bleibt, das Konto sinkt (cs_soz_xp).
scoreboard players operation @s cs_xp_n = @s xp
scoreboard players set @s xp 0
scoreboard players enable @s xp
execute unless score @s cs_id matches 1.. run function createa:sozial/neu
function createa:sozial/konto
# moegliche Level = Guthaben / 3 min
scoreboard players operation @s cs_tmp = @s cs_soz_konto
execute if score @s cs_tmp matches ..0 run return run function createa:sozial/xp_keine with storage createa:konto
scoreboard players operation @s cs_tmp /= #3600 cs_tmp
execute store result storage createa:xp max int 1 run scoreboard players get @s cs_tmp
execute if score @s cs_tmp matches ..0 run return run function createa:sozial/xp_keine with storage createa:konto
execute if score @s cs_xp_n > @s cs_tmp run return run function createa:sozial/xp_zu_viel with storage createa:xp
# tauschen
execute store result storage createa:xp n int 1 run scoreboard players get @s cs_xp_n
scoreboard players operation @s cs_tmp = @s cs_xp_n
scoreboard players operation @s cs_tmp *= #3600 cs_tmp
scoreboard players operation @s cs_soz_xp += @s cs_tmp
function createa:sozial/konto
function createa:sozial/teams
function createa:sozial/xp_geben with storage createa:xp
