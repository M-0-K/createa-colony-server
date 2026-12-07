# Fuer Admins im Spiel: Sozialkonten aller Spieler, die online sind
tag @s add cs_frager
tellraw @s ["",{"text":"— Sozialkonten (online) —","color":"gold","bold":true}]
execute as @a run function createa:sozial/liste_zeile
tellraw @s ["",{"text":"Alle, auch offline, in Minuten: /scoreboard objectives setdisplay sidebar cs_konto","color":"dark_gray","italic":true}]
tag @s remove cs_frager
