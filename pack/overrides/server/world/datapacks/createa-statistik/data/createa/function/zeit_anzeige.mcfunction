scoreboard players add @s cs_zeit 0
scoreboard players operation @s cs_h = @s cs_zeit
scoreboard players operation @s cs_h /= #72000 cs_tmp
scoreboard players operation @s cs_m = @s cs_zeit
scoreboard players operation @s cs_m %= #72000 cs_tmp
scoreboard players operation @s cs_m /= #1200 cs_tmp
execute store result storage createa:tmp h int 1 run scoreboard players get @s cs_h
execute store result storage createa:tmp m int 1 run scoreboard players get @s cs_m
function createa:zeit_setzen with storage createa:tmp
