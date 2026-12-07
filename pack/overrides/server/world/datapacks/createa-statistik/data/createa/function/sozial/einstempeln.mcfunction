tag @s add cs_dienst
scoreboard players set @s cs_afk 0
execute store result score @s cs_ry_alt run data get entity @s Rotation[0] 10
execute store result score @s cs_rp_alt run data get entity @s Rotation[1] 10
function createa:sozial/konto
function createa:sozial/einstempeln_text with storage createa:konto
playsound minecraft:block.note_block.bell master @s ~ ~ ~ 1 1.4
function createa:sozial/bossbar
