# @s ist eingestempelt
function createa:sozial/ort
execute unless entity @s[tag=cs_dorf] run return run function createa:sozial/verlassen
function createa:sozial/afk
execute if score @s cs_afk matches 120.. run title @s actionbar ["",{"text":"⏸ Sozialdienst pausiert","color":"yellow"},{"text":" – du warst 2 min untätig. Schau dich um, dann läuft die Uhr weiter.","color":"gray"}]
execute unless score @s cs_afk matches 120.. run scoreboard players add @s cs_soz_dienst 20
execute unless score @s cs_afk matches 120.. run scoreboard players add @s cs_sozial 20
function createa:sozial/bossbar
