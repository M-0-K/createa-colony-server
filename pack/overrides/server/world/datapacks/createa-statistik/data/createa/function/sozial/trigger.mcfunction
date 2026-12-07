# /trigger dienst: ein- oder ausstempeln
scoreboard players set @s dienst 0
scoreboard players enable @s dienst
execute unless score @s cs_id matches 1.. run function createa:sozial/neu
execute if entity @s[tag=cs_dienst] run return run function createa:sozial/ausstempeln
function createa:sozial/ort
execute unless entity @s[tag=cs_dorf] run return run function createa:sozial/nicht_im_dorf with storage createa:sozial bereich
function createa:sozial/einstempeln
