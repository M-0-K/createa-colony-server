tag @s remove cs_dienst
execute store result storage createa:tmp id int 1 run scoreboard players get @s cs_id
function createa:sozial/bossbar_aus with storage createa:tmp
