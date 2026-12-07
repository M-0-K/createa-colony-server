# Minuten in @s cs_tmp -> Stunden cs_dh, Restminuten cs_dm
scoreboard players operation @s cs_dh = @s cs_tmp
scoreboard players operation @s cs_dh /= #60 cs_tmp
scoreboard players operation @s cs_dm = @s cs_tmp
scoreboard players operation @s cs_dm %= #60 cs_tmp
