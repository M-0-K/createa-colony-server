# Spieler ist wieder online: ausstempeln (falls beim Verlassen eingestempelt) und an das Konto erinnern
scoreboard players set @s cs_beitritt 0
execute unless score @s cs_id matches 1.. run function createa:sozial/neu
execute if entity @s[tag=cs_dienst] run function createa:sozial/ausstempeln_still
function createa:sozial/konto
execute if score @s cs_konto matches ..-1 run function createa:sozial/hinweis with storage createa:konto
execute if score @s cs_soz_konto matches ..-144000 run function createa:sozial/warnung
tellraw @s ["",{"text":"Alle Befehle: ","color":"gray"},{"text":"/trigger hilfe","color":"yellow","clickEvent":{"action":"run_command","value":"/trigger hilfe"}}]
