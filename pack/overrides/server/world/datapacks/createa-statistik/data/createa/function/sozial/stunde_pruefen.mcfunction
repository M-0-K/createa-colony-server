scoreboard players operation @s cs_tmp = @s cs_sozial
scoreboard players operation @s cs_tmp /= #72000 cs_tmp
execute if score @s cs_tmp > @s cs_soz_h run function createa:sozial/stunde_geschafft
scoreboard players operation @s cs_soz_h = @s cs_tmp
