# Spieler zum ersten Mal seit Einfuehrung der Sozialstunden gesehen: bisherige Spielzeit ist schuldenfrei
scoreboard players add @s cs_zeit 0
scoreboard players operation @s cs_soz_basis = @s cs_zeit
scoreboard players add @s cs_sozial 0
scoreboard players add @s cs_soz_dienst 0
scoreboard players add #naechste_id cs_tmp 1
scoreboard players operation @s cs_id = #naechste_id cs_tmp
scoreboard players operation @s cs_soz_h = @s cs_sozial
scoreboard players operation @s cs_soz_h /= #72000 cs_tmp
scoreboard players enable @s dienst
scoreboard players enable @s xp
